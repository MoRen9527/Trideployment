import { resolve } from "node:path";

/** Environment-driven configuration for TriDeployment. */
export interface TriDeployConfig {
  /** Root directory for all module repos. */
  reposRoot: string;

  /** Default git remote. */
  gitRemote: string;

  /** Default git branch. */
  gitBranch: string;

  /** Default health check timeout in ms. */
  healthTimeoutMs: number;

  /** Max parallel deployments. */
  maxParallel: number;
}

export function readConfig(): TriDeployConfig {
  return {
    reposRoot: resolve(
      process.env.TRIDEPLOY_REPOS_ROOT ??
        resolve(process.cwd(), "..")
    ),
    gitRemote: process.env.TRIDEPLOY_GIT_REMOTE ?? "origin",
    gitBranch: process.env.TRIDEPLOY_GIT_BRANCH ?? "main",
    healthTimeoutMs: parseInt(
      process.env.TRIDEPLOY_HEALTH_TIMEOUT_MS ?? "30000",
      10
    ),
    maxParallel: parseInt(
      process.env.TRIDEPLOY_MAX_PARALLEL ?? "4",
      10
    ),
  };
}
