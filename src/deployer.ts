import type { DeployTarget, ModuleDeployConfig, DeployResult, DeployStatus } from "./types.js";
import { getModuleConfig, listModules } from "./registry.js";

export class Deployer {
  constructor(private target: DeployTarget) {}

  /** Deploy a module by name from the registry. */
  async deploy(moduleName: string): Promise<DeployResult> {
    const config = getModuleConfig(moduleName);
    if (!config) {
      return {
        success: false,
        moduleName,
        target: this.target.constructor.name,
        buildLogs: [],
        error: `Unknown module: ${moduleName}. Known modules: ${listModuleNames().join(", ")}`,
        deployedAt: new Date().toISOString(),
      };
    }
    return this.target.deploy(config);
  }

  /** Deploy with a custom config (not in registry). */
  async deployConfig(config: ModuleDeployConfig): Promise<DeployResult> {
    return this.target.deploy(config);
  }

  /** Stop a running module. */
  async stop(moduleName: string): Promise<void> {
    return this.target.stop(moduleName);
  }

  /** Get status of a module. */
  async status(moduleName: string): Promise<DeployStatus> {
    return this.target.status(moduleName);
  }
}

function listModuleNames(): string[] {
  return listModules().map((m) => m.name);
}

export function createDeployer(target: DeployTarget): Deployer {
  return new Deployer(target);
}
