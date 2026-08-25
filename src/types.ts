/**
 * DeployTarget — pluggable deployment target interface.
 * Local process (Phase 1), Docker (Phase 2), K3s/K8s (Phase 3).
 */
export interface DeployTarget {
  /** Deploy a module and return the result. */
  deploy(config: ModuleDeployConfig): Promise<DeployResult>;

  /** Stop the deployed module. */
  stop(moduleName: string): Promise<void>;

  /** Get current status of a deployed module. */
  status(moduleName: string): Promise<DeployStatus>;

  /** List all running instance names. */
  listRunning(): string[];
}

/** Per-module deployment configuration. */
export interface ModuleDeployConfig {
  /** Module name (e.g. "TriMC", "TriModel"). */
  name: string;

  /** Absolute path to the module's repository root. */
  repoPath: string;

  /** Git remote to pull from (default: origin). */
  gitRemote?: string;

  /** Git branch to deploy (default: main). */
  gitBranch?: string;

  /** Commands to run for build (e.g. ["npm install", "npm run build"]). */
  build: BuildStep[];

  /** Command to start the module. */
  start: StartCommand;

  /** Environment variables to set when starting. */
  env?: Record<string, string>;

  /** HTTP health check URL (e.g. http://localhost:18720/healthz). */
  healthUrl?: string;

  /** Port the module listens on. */
  port?: number;

  /** Max wait time for health check in ms (default: 30000). */
  healthTimeoutMs?: number;
}

export interface BuildStep {
  /** Shell command to run. */
  command: string;

  /** Working directory relative to repoPath (default: repo root). */
  cwd?: string;
}

export interface StartCommand {
  /** Shell command to start the module. */
  command: string;

  /** Working directory relative to repoPath. */
  cwd?: string;
}

export interface DeployResult {
  /** Whether deployment succeeded. */
  success: boolean;

  /** Module name. */
  moduleName: string;

  /** Deployment target type (e.g. "local", "docker", "k3s"). */
  target: string;

  /** Process ID (local target) or container ID (Docker/K8s). */
  instanceId?: string;

  /** Port the module is running on. */
  port?: number;

  /** Health check result. */
  health?: HealthStatus;

  /** Error message if failed. */
  error?: string;

  /** Build output logs. */
  buildLogs: string[];

  /** Timestamp of deployment. */
  deployedAt: string;
}

export interface HealthStatus {
  healthy: boolean;
  statusCode?: number;
  responseTimeMs?: number;
  url: string;
}

export interface DeployStatus {
  moduleName: string;
  running: boolean;
  instanceId?: string;
  port?: number;
  pid?: number;
  uptime?: number;
  health?: HealthStatus;
}
