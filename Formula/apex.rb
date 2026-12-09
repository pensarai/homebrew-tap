class Apex < Formula
  desc "AI-powered penetration testing CLI tool with terminal UI"
  homepage "https://github.com/pensarai/apex"
  version "2.8.0"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/pensarai/apex/releases/download/v2.8.0/pensar-darwin-arm64.tar.gz"
      sha256 "b2754f7f81a9a4adcdf72cb4e1dc11deeb9153ba4203b51918411e8893ce30a0"
    end
    on_intel do
      url "https://github.com/pensarai/apex/releases/download/v2.8.0/pensar-darwin-x64.tar.gz"
      sha256 "342f4849f4e67a87538130be5ddb9c4b8260b98c5c92a4cd36753aca899a2c17"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/pensarai/apex/releases/download/v2.8.0/pensar-linux-x64.tar.gz"
      sha256 "8f8ff91e49e1963b2f20475adfdf39750a5b57f2bf41f3568998ed2011cda4f8"
    end
    on_arm do
      url "https://github.com/pensarai/apex/releases/download/v2.8.0/pensar-linux-arm64.tar.gz"
      sha256 "861b8cff6ac9139d99a8668f557065d1b94a6041ac461065a6d76f31e34e7114"
    end
  end

  def install
    bin.install "pensar"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/pensar --version")
  end
end
