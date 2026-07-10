#!/usr/bin/env node
/**
 * TriDeploy CLI — automated deployment for TriMetaverse modules.
 *
 * Usage:
 *   trideploy deploy <moduleName> [--target local|docker|k3s]
 *   trideploy deploy-all [--target local|docker|k3s]
 *   trideploy stop <moduleName>
 *   trideploy status <moduleName>
 *   trideploy list
 *   trideploy cleanup
 *   trideploy --help
 */
import { createDeployer } from "./deployer.js";
import { LocalTarget } from "./targets/local.js";
import type { DeployTarget, ModuleDeployConfig } from "./types.js";
import { listModules } from "./registry.js";

const HELP = `TriDeploy — TriMetaverse deployment automation

Usage:
  trideploy deploy <moduleName> [--target <target>]
  trideploy deploy-all [--target <target>]
  trideploy stop <moduleName>
  trideploy status <moduleName>
  trideploy list
  trideploy cleanup
  trideploy --help

Targets: local (default), docker, k3s (future)

Examples:
  trideploy deploy TriMC
  trideploy deploy TriMC --target local
  trideploy deploy-all
  trideploy list
  trideploy status TriMC`;

function parseTargetFlag(args: string[]): { target: string; remaining: string[] } {
  const targetIdx = args.findIndex((a) => a === "--target");
  if (targetIdx >= 0 && targetIdx + 1 < args.length) {
    const target = args[targetIdx + 1];
    args.splice(targetIdx, 2);
    return { target, remaining: args };
  }
  return { target: "local", remaining: args };
}

function createTarget(targetName: string, configs?: ModuleDeployConfig[]): DeployTarget {
  switch (targetName) {
    case "local":
      return new LocalTarget(configs);
    case "docker":
    case "k3s":
      throw new Error(`Target "${targetName}" is not implemented yet. Only "local" is available in Phase 1.`);
    default:
      throw new Error(`Unknown target: "${targetName}". Supported: local, docker, k3s`);
  }
}

async function main() {
  const args = process.argv.slice(2);

  if (args.includes("--help") || args.includes("-h")) {
    console.log(HELP);
    process.exit(0);
  }

  const { target: targetName, remaining } = parseTargetFlag(args);
  const command = remaining[0]?.toLowerCase();
  const moduleName = remaining[1];

  const target = createTarget(targetName, listModules());
  const deployer = createDeployer(target);

  switch (command) {
    case "deploy": {
      if (!moduleName) {
        console.error("Usage: trideploy deploy <moduleName>");
        process.exit(1);
      }
      console.log(`Deploying ${moduleName}...`);
      const result = await deployer.deploy(moduleName);
      console.log(JSON.stringify(result, null, 2));
      process.exit(result.success ? 0 : 1);
    }

    case "deploy-all": {
      const modules = listModules();
      console.log(`Deploying ${modules.length} modules: ${modules.map(m => m.name).join(", ")}`);
      const results: Record<string, unknown> = {};
      let allOk = true;
      for (const m of modules) {
        console.log(`\n--- ${m.name} ---`);
        try {
          const result = await deployer.deploy(m.name);
          results[m.name] = result;
          if (!result.success) allOk = false;
          console.log(`${m.name}: ${result.success ? "OK" : "FAILED"} ${result.error ?? ""}`);
        } catch (err: any) {
          results[m.name] = { success: false, error: err.message };
          allOk = false;
          console.log(`${m.name}: ERROR ${err.message}`);
        }
      }
      console.log(`\ndeploy-all ${allOk ? "succeeded" : "completed with failures"}`);
      process.exit(allOk ? 0 : 1);
    }

    case "stop": {
      if (!moduleName) {
        console.error("Usage: trideploy stop <moduleName>");
        process.exit(1);
      }
      console.log(`Stopping ${moduleName}...`);
      await deployer.stop(moduleName);
      console.log(`${moduleName} stopped.`);
      break;
    }

    case "status": {
      if (!moduleName) {
        console.error("Usage: trideploy status <moduleName>");
        process.exit(1);
      }
      const status = await deployer.status(moduleName);
      console.log(JSON.stringify(status, null, 2));
      break;
    }

    case "list": {
      const modules = listModules();
      console.log("Known modules:");
      for (const m of modules) {
        console.log(`  ${m.name} — ${m.repoPath} (port: ${m.port ?? "N/A"})`);
      }
      console.log(`\nRunning instances: ${target.listRunning().join(", ") || "(none)"}`);
      break;
    }

    case "cleanup": {
      // Kill tracked instances
      const running = target.listRunning();
      if (running.length > 0) {
        console.log(`Cleaning up ${running.length} tracked instance(s): ${running.join(", ")}`);
        for (const name of running) {
          await deployer.stop(name);
          console.log(`  Stopped: ${name}`);
        }
      }

      // Also kill any zombie node processes on known ports
      let zombieCount = 0;
      const modules = listModules();
      for (const m of modules) {
        if (!m.port) continue;
        try {
          const { execSync } = await import("node:child_process");
          const output = execSync(`netstat -ano | findstr :${m.port}`, {
            encoding: "utf-8",
            windowsHide: true,
            stdio: ["ignore", "pipe", "ignore"],
          });
          for (const line of output.split("\n")) {
            // Only kill LISTENING sockets, skip TIME_WAIT (PID 0) and other states
            const trimmed = line.trim();
            if (!trimmed.includes("LISTENING")) continue;
            const pidMatch = trimmed.match(/(\d+)\s*$/);
            if (pidMatch && pidMatch[1] !== "0") {
              const pid = pidMatch[1];
              console.log(`  Cleaning zombie on port ${m.port} (PID ${pid})`);
              try {
                execSync(`taskkill /PID ${pid} /F`, { windowsHide: true, stdio: "ignore" });
                zombieCount++;
              } catch { /* already dead */ }
            }
          }
        } catch { /* no listeners on this port */ }
      }
      if (running.length === 0 && zombieCount === 0) {
        console.log("No running instances or zombies to clean up.");
      } else {
        console.log(`Cleanup complete: ${running.length} tracked stopped, ${zombieCount} zombies killed.`);
      }
      break;
    }

    default:
      console.error(`Unknown command: "${command}"`);
      console.error("Usage: trideploy <deploy|deploy-all|stop|status|list|cleanup> [moduleName] [--target <target>]");
      console.error("Run: trideploy --help");
      process.exit(1);
  }
}

main().catch((err) => {
  console.error("Fatal:", err.message);
  process.exit(1);
});