class SbtShellMcp < Formula
  desc "CLI for controlling warm sbt sessions over MCP via tmux"
  homepage "https://github.com/lemo-nade-room/sbt-shell-mcp"
  license "Apache-2.0"
  head "https://github.com/lemo-nade-room/sbt-shell-mcp.git", branch: "main"

  depends_on "swift" => :build

  def install
    args = ["build", "-c", "release", "--product", "sbt-shell-mcp"]
    args << "--static-swift-stdlib" if OS.linux?
    system "swift", *args
    bin.install ".build/release/sbt-shell-mcp"
  end

  test do
    assert_match "USAGE:", shell_output("#{bin}/sbt-shell-mcp --help")
  end
end
