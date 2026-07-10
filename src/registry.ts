import { readConfig } from "./config.js";
import type { TriDeployConfig } from "./config.js";
import type { ModuleDeployConfig } from "./types.js";

let registry: ModuleDeployConfig[] | null = null;
let configRef: TriDeployConfig | null = null;

function cfg(): TriDeployConfig {
  if (!configRef) configRef = readConfig();
  return configRef;
}

export function getModuleConfig(name: string): ModuleDeployConfig | undefined {
  return listModules().find((m) => m.name.toLowerCase() === name.toLowerCase());
}

export function listModules(): ModuleDeployConfig[] {
  if (registry) return registry;
  const c = cfg();
  const r = c.reposRoot;

  registry = [
    {
      name: "TriModel",
      repoPath: `${r}/TriModel`,
      build: [
        { command: "npm install" },
        { command: "npx tsc" },
      ],
      start: { command: "echo 'TriModel is a library, nothing to start'" },
    },
    {
      name: "TriMC",
      repoPath: `${r}/TriMC`,
      build: [
        { command: "npm install" },
      ],
      start: {
        command: "node dist/src/index.js",
      },
      env: {
        TRIMC_PORT: "18720",
        DEEPSEEK_API_KEY: process.env.DEEPSEEK_API_KEY ?? "",
      },
      healthUrl: "http://localhost:18720/healthz",
      port: 18720,
    },
    {
      name: "TriGateway",
      repoPath: `${r}/TriGateway`,
      build: [
        { command: "npm install" },
        { command: "npx tsc" },
      ],
      start: {
        command: "node dist/src/server/app.js",
      },
      env: {
        PORT: "18721",
      },
      healthUrl: "http://localhost:18721/healthz",
      port: 18721,
    },
    {
      name: "TriDeployment",
      repoPath: `${r}/TriDeployment`,
      build: [
        { command: "npm install" },
        { command: "npx tsc" },
      ],
      start: { command: "echo 'TriDeployment is a CLI tool, nothing to start'" },
    },
    {
      name: "TriTest",
      repoPath: `${r}/TriTest`,
      build: [
        { command: "npm install" },
        { command: "npx tsc" },
      ],
      start: { command: "echo 'TriTest is a CLI tool, nothing to start'" },
    },
  ];

  return registry;
}

export { registry as moduleRegistry };