/**
 * TriDeployment unit tests.
 * Tests: registry, deployer, config, local target lifecycle.
 */
import { Deployer, LocalTarget, readConfig, listModules, getModuleConfig } from "../src/index.js";

describe("config", () => {
  it("reads defaults when no env vars set", () => {
    const c = readConfig();
    expect(c.gitRemote).toBe("origin");
    expect(c.gitBranch).toBe("main");
    expect(c.healthTimeoutMs).toBe(30000);
    expect(c.maxParallel).toBe(4);
    expect(c.reposRoot).toBeTruthy();
  });

  it("reads env vars when set", () => {
    process.env.TRIDEPLOY_GIT_BRANCH = "develop";
    process.env.TRIDEPLOY_HEALTH_TIMEOUT_MS = "15000";
    const c = readConfig();
    expect(c.gitBranch).toBe("develop");
    expect(c.healthTimeoutMs).toBe(15000);
    delete process.env.TRIDEPLOY_GIT_BRANCH;
    delete process.env.TRIDEPLOY_HEALTH_TIMEOUT_MS;
  });
});

describe("registry", () => {
  it("lists known modules", () => {
    const modules = listModules();
    expect(modules.length).toBeGreaterThanOrEqual(2);
  });

  it("finds TriMC config", () => {
    const config = getModuleConfig("TriMC");
    expect(config).toBeTruthy();
    expect(config!.name).toBe("TriMC");
    expect(config!.port).toBe(18720);
    expect(config!.build.length).toBeGreaterThan(0);
  });

  it("finds TriModel config", () => {
    const config = getModuleConfig("TriModel");
    expect(config).toBeTruthy();
    expect(config!.name).toBe("TriModel");
  });

  it("returns undefined for unknown module", () => {
    expect(getModuleConfig("NonExistent")).toBeUndefined();
  });

  it("case-insensitive lookup", () => {
    expect(getModuleConfig("trimc")).toBeTruthy();
  });
});

describe("Deployer", () => {
  it("returns error for unknown module", async () => {
    const target = new LocalTarget();
    const deployer = new Deployer(target);
    const result = await deployer.deploy("UnknownModule");
    expect(result.success).toBe(false);
    expect(result.error).toContain("Unknown module");
  });

  it("reports error for non-existent repo path", async () => {
    const target = new LocalTarget();
    const deployer = new Deployer(target);
    const result = await deployer.deployConfig({
      name: "FakeModule",
      repoPath: "/nonexistent/path/to/repo",
      build: [],
      start: { command: "echo hi" },
    });
    expect(result.success).toBe(false);
    expect(result.error).toContain("not found");
  });

  it("status returns not-running for unknown module", async () => {
    const target = new LocalTarget();
    const status = await target.status("UnknownModule");
    expect(status.running).toBe(false);
  });
});
