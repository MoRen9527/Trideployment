#!/usr/bin/env node
/**
 * TriDeploy CLI — automated deployment for TriMetaverse modules.
 *
 * Usage:
 *   node dist/src/cli.js deploy <moduleName>
 *   node dist/src/cli.js deploy-all
 *   node dist/src/cli.js stop <moduleName>
 *   node dist/src/cli.js status <moduleName>
 *   node dist/src/cli.js list
 *   node dist/src/cli.js cleanup
 */
import { createDeployer } from "./deployer.js";
import { LocalTarget } from "./targets/local.js";
import { listModules } from "./registry.js";

async function main() {
  const args = process.argv.slice(2);
  const command = args[0]?.toLowerCase();
  const moduleName = args[1];

  const target = new LocalTarget();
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
      console.log(`$;moduleName} stopped.`);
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
      const running = target.listRunning();
      if (running.length === 0) {
        console.log("No running instances to clean up.");
        break;
      }
      console.log(`Cleaning up ${running.length} instance(s): ${running.join(", ")}`);
      for (const name of running) {
        await deployer.stop(name);
        console.log(`  Stopped: ${name}`);
      }
      // Also kill any zombie node processes on known ports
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
            const pidMatch = line.trim().match(/(\d+)\s*$/);
            if (pidMatch) {
              const pid = pidMatch[1];
              console.log(`  Cleaning zombie on port ${m.port} (PID ${pid})`);
              try {
                execSync(`taskkill /PID ${pid} /F`, { windowsHide: true, stdio: "ignore" });
              } catch { /* already dead */ }
            }
          }
        } catch { /* no listeners on this port */ }
      }
      console.log("Cleanup complete.");
      break;
    }

    default:
      console.error("Usage: trideploy <deploy|deploy-all|stop|status|list|cleanup> [moduleName]");
      process.exit(1);
  }
}

main().catch((err) => {
  console.error("Fatal:", err.message);
  process.exit(1);
});