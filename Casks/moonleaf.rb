cask "moonleaf" do
  version "4.2.1"
  sha256 "40de903019105e1348a139ef1b56e023d783921dfa4346e780d8845a6bebbeed"

  url "https://github.com/shiquda/moonleaf/releases/download/v#{version}/moonleaf.dmg"
  name "moonleaf"
  desc "Wallpaper engine with shuffling, per-desktop wallpapers and a wallpaper browser"
  homepage "https://shiquda.github.io/moonleaf"

  livecheck do
    url "https://github.com/shiquda/moonleaf/releases/latest/download/latest"
    regex(/^v?(\d+(?:\.\d+)*(?:\.beta\.\d+)?)$/i)
  end

  auto_updates true
  depends_on macos: :monterey

  app "moonleaf.app"

  zap trash: [
    "~/.config/moonleaf",
    "~/.local/share/macpaper",
    "~/Library/LaunchAgents/com.naomisphere.macpaper.app.plist",
  ]
end
