class Wrangler < Formula
  desc "CLI tool for Cloudflare Workers"
  homepage "https://developers.cloudflare.com/workers/"
  url "https://registry.npmjs.org/wrangler/-/wrangler-4.172.1.tgz"
  sha256 "4d8153b482306132e20439159b45674a4dced1c257fb67db64a8647d7c3bfb17"
  license any_of: ["Apache-2.0", "MIT"]
  revision 1

  bottle do
    manifest_sha256 "4963ac372706b4e6f04b8958381d5871806216dc072a1cded9712cd93745652f"
    sha256 cellar: :any, arm64_golden_gate: "f48413b76edc5b5cbb1b214f0c64070ab4e10d573c8c56954ba0f090909d4eaf"
    sha256 cellar: :any, arm64_tahoe:       "f48413b76edc5b5cbb1b214f0c64070ab4e10d573c8c56954ba0f090909d4eaf"
    sha256 cellar: :any, arm64_sequoia:     "f48413b76edc5b5cbb1b214f0c64070ab4e10d573c8c56954ba0f090909d4eaf"
    sha256 cellar: :any, arm64_linux:       "6bda6084b8174b590809bd139395e9a8d0921cf5cd188a060641d352fda5a424"
    sha256 cellar: :any, x86_64_linux:      "8b5f252821690fb096e13f9dbd5aaa27c321fd25a3cd3d54f7bdc86b78752928"
  end

  depends_on "node"
  depends_on "workerd"

  # The test runs a Worker through `workerd` on localhost.
  allow_network_access! [:build, :test]

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink Dir["#{libexec}/bin/wrangler*"]

    node_modules = libexec/"lib/node_modules/wrangler/node_modules"
    deuniversalize_machos node_modules/"fsevents/fsevents.node" if OS.mac?

    # Use Homebrew's `workerd` instead of the prebuilt one from npm
    node_modules.glob("@cloudflare/workerd-*/bin/workerd").each do |workerd|
      ln_sf (formula_opt_bin("workerd")/"workerd").relative_path_from(workerd.dirname), workerd
    end

    generate_completions_from_executable(bin/"wrangler", "complete", shells: [:bash, :zsh, :fish, :pwsh])
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/wrangler -v")
    assert_match "Required Worker name missing", shell_output("#{bin}/wrangler secret list 2>&1", 1)

    (testpath/"index.js").write <<~JS
      export default {
        async fetch() {
          return new Response("Hello from wrangler!");
        }
      };
    JS
    # Without a compatibility date `wrangler dev` uses its default, which `workerd` must support.
    port = free_port
    pid = spawn bin/"wrangler", "dev", "index.js", "--ip", "127.0.0.1", "--port", port.to_s
    begin
      assert_equal "Hello from wrangler!", shell_output("curl --silent --retry 15 --retry-connrefused " \
                                                        "--retry-delay 1 http://127.0.0.1:#{port}")
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
