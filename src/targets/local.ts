/**
 * LocalDeployTarget — deploys modules as local processes.
 * Phase 1: direct process spawn. Future: Docker, K3s/K8s.
 */
import { spawn, type ChildProcess, execSync } from "node:child_process";
import { existsSync } from "node:fs";
import type {
  DeployTarget,
  ModuleDeployConfig,
  DeployResult,
  DeployStatus,
  HealthStatus,
} from "../types.js";

interface RunningInstance {
  process: ChildProcess;
  config: ModuleDeployConfig;
  startTime: number;
  pid: number;
}

export class LocalTarget implements DeployTarget {
  private instances = new Map<string, RunningInstance>();
  private knownConfigs: ModuleDeployConfig[];

  /**
   * @param knownConfigs Optional module configs for cross-process status lookup.
   * When a status check is called from a different CLI invocation, the in-memory
   * instances map is empty. If knownConfigs is provided, port-based fallback is used.
   */
  constructor(knownConfigs?: ModuleDeployConfig[]) {
    this.knownConfigs = knownConfigs ?? [];
  }

  async deploy(config: ModuleDeployConfig): Promise<DeployResult> {
    const buildLogs: string[] = [];

    // Validate repo exists
    if (!existsSync(config.repoPath)) {
      return {
        success: false,
        moduleName: config.name,
        target: "local",
        buildLogs,
        error: `Repository not found at ${config.repoPath}`,
        deployedAt: new Date().toISOString(),
      };
    }

    // Stop existing instance
    await this.stop(config.name);

    // Run build steps
    for (const step of config.build) {
      const cwd = step.cwd
        ? `${config.repoPath}/${step.cwd}`
        : config.repoPath;
      buildLogs.push(`[build] ${step.command} (cwd: ${cwd})`);
      try {
        const output = execSync(step.command, {
          cwd,
          encoding: "utf-8",
          timeout: 120_000,
          windowsHide: true,
        });
        buildLogs.push(output.trim());
      } catch (err: any) {
        buildLogs.push(`BUILD FAILED: ${err.message}`);
        return {
          success: false,
          moduleName: config.name,
          target: "local",
          buildLogs,
          error: `Build step failed: ${step.command} — ${err.message}`,
          deployedAt: new Date().toISOString(),
        };
      }
    }

    // Start the process
    const startCwd = config.start.cwd
      ? `${config.repoPath}/${config.start.cwd}`
      : config.repoPath;

    const env = { ...process.env, ...config.env };

    buildLogs.push(`[start] ${config.start.command} (cwd: ${startCwd})`);

    const proc = spawn(config.start.command, [], {
      cwd: startCwd,
      env,
      shell: true,
      windowsHide: true,
      stdio: "pipe",
    });

    const startTime = Date.now();

    proc.stdout?.on("data", (data) => {
      buildLogs.push(`[stdout] ${data.toString().trim()}`);
    });

    proc.stderr?.on("data", (data) => {
      buildLogs.push(`[stderr] ${data.toString().trim()}`);
    });

    proc.on("exit", (code) => {
      buildLogs.push(`[exit] process exited with code ${code}`);
      this.instances.delete(config.name);
    });

    this.instances.set(config.name, {
      process: proc,
      config,
      startTime,
      pid: proc.pid ?? 0,
    });

    // Health check
    let health: HealthStatus | undefined;
    const healthUrl = config.healthUrl ?? `http://localhost:${config.port}/healthz`;
    const timeout = config.healthTimeoutMs ?? 30000;
    const start = Date.now();

    while (Date.now() - start < timeout) {
      try {
        const res = await fetch(healthUrl, { signal: AbortSignal.timeout(3000) });
        health = {
          healthy: res.ok,
          statusCode: res.status,
          responseTimeMs: Date.now() - start,
          url: healthUrl,
        };
        break;
      } catch {
        await new Promise((r) => setTimeout(r, 500));
      }
    }

    if (!health) {
      health = { healthy: false, url: healthUrl };
    }

    return {
      success: health.healthy,
      moduleName: config.name,
      target: "local",
      instanceId: String(proc.pid ?? ""),
      port: config.port,
      health,
      buildLogs,
      error: health.healthy
        ? undefined
        : `Health check failed for ${healthUrl} after ${timeout}ms`,
      deployedAt: new Date().toISOString(),
    };
  }

  async stop(moduleName: string): Promise<void> {
    const instance = this.instances.get(moduleName);
    if (!instance) return;

    try {
      // Kill the process tree on Windows
      if (process.platform === "win32") {
        execSync(`taskkill /PID ${instance.pid} /T /F`, {
          windowsHide: true,
          stdio: "ignore",
        });
      } else {
        instance.process.kill("SIGTERM");
      }
    } catch {
      // Process may already be dead
    }
    this.instances.delete(moduleName);
  }

  async status(moduleName: string): Promise<DeployStatus> {
    const instance = this.instances.get(moduleName);
    if (!instance) {
      // Fallback: check by port if we know it
      const knownModules = this.knownConfigs;
      const config = knownModules.find(
        (m) => m.name.toLowerCase() === moduleName.toLowerCase()
      );
      if (config?.port) {
        const healthUrl = config.healthUrl ?? `http://localhost:${config.port}/healthz`;
        try {
          const res = await fetch(healthUrl, { signal: AbortSignal.timeout(2000) });
          return {
            moduleName,
            running: true,
            port: config.port,
            health: {
              healthy: res.ok,
              statusCode: res.status,
              responseTimeMs: 0,
              url: healthUrl,
            },
          };
        } catch {
          return { moduleName, running: false, port: config.port };
        }
      }
      return { moduleName, running: false };
    }

    const config = instance.config;
    let health: HealthStatus | undefined;
    const healthUrl = config.healthUrl ?? `http://localhost:${config.port}/healthz`;

    try {
      const res = await fetch(healthUrl, { signal: AbortSignal.timeout(3000) });
      health = {
        healthy: res.ok,
        statusCode: res.status,
        responseTimeMs: 0,
        url: healthUrl,
      };
    } catch {
      health = { healthy: false, url: healthUrl };
    }

    return {
      moduleName,
      running: instance.process.exitCode === null,
      instanceId: String(instance.pid),
      port: config.port,
      pid: instance.pid,
      uptime: Date.now() - instance.startTime,
      health,
    };
  }

  /** List all running instances. */
  listRunning(): string[] {
    return Array.from(this.instances.keys());
  }
}
