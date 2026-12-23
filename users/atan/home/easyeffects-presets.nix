# EasyEffects community presets from JackHack96/EasyEffects-Presets.
# Installed as user data (not a community preset package) so they remain
# selectable as local presets and can be autoloaded.
{ lib, pkgs, ... }:

let
  presets = pkgs.fetchFromGitHub {
    owner = "JackHack96";
    repo = "EasyEffects-Presets";
    rev = "1ac92c9be57bdfccec3fb9820924f9a870a9d56f";
    hash = "sha256-Nd4LOgiZyrrkXeWfpBfrEkZwJ+i/xVjg6EPNf/+sGjw=";
  };

  # The upstream installer fetches this preset from a separate repository.
  laptopPreset = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/Digitalone1/EasyEffects-Presets/06662ef4f6c402f2f7b1f3cb92b68c5ca7e8cf63/LoudnessEqualizer.json";
    hash = "sha256-72Zk7ZJSTxRRZ1rbmDk8WYVv6oZyB1mSoNkXjOjmjVw=";
  };

  presetNames = [
    "Advanced Auto Gain.json"
    "Bass Boosted.json"
    "Bass Enhancing + Perfect EQ - Low Latency.json"
    "Bass Enhancing + Perfect EQ.json"
    "Boosted.json"
    "Dolby Atmos.json"
    "Loudness+Autogain.json"
    "Perfect EQ.json"
    "Speaker Sync.json"
  ];

  impulseResponses = [
    "Accudio ((48kHz Z.E.)) Earpods HIFI.irs"
    "Accudio ((48kHz Z.E.)) MDR-E9LP HIFI.irs"
    "Accudio ((48kHz Z.E.)) MDR-E9LP SM beyerT1.irs"
    "Accudio ((48kHz Z.E.)) MDR-E9LP SM SRH940.irs"
    "Accudio ((48kHz Z.E.)) MDR-E9LP SM XBA3.irs"
    "Accudio ((48kHz Z.E.)) MDR-XB500 HIFI.irs"
    "Accudio ((48kHz Z.E.)) XBA-H3 HIFI.irs"
    "Accudio ((48kHz Z.E.)) XBA-H3 SM beyerT1.irs"
    "Accudio ((48kHz Z.E.)) XBA-H3 SM SRH940.irs"
    "Accudio ((48kHz Z.E.)) XBA-H3 SM XBA4.irs"
    "Creative X-Fi ((Z-Edition)) Crystalizer 10 + Expand 10.irs"
    "Dolby ATMOS ((128K MP3)) 1.Default.irs"
    "HTC Beats Audio ((Z-Edition)).irs"
    "MaxxAudio Pro ((128K MP3)) 4.Music w MaxxSpace Low Latency.irs"
    "MaxxAudio Pro ((128K MP3)) 4.Music w MaxxSpace.irs"
    "Razor Surround ((48k Z-Edition)) 1.Stereo +0 Bass Low Latency.irs"
    "Razor Surround ((48k Z-Edition)) 2.Stereo +20 bass Low Latency.irs"
    "Razor Surround ((48k Z-Edition)) 2.Stereo +20 bass.irs"
    "Razor Surround ((48k Z-Edition)) 3.Stereo +30 Bass Low Latency.irs"
    "Razor Surround ((48k Z-Edition)) 4.Stereo +50 Bass Low Latency.irs"
    "Razor Surround ((48k Z-Edition)) 5.Stereo +70 Bass Low Latency.irs"
    "Razor Surround ((48k Z-Edition)) 6.Stereo +80 Bass Low Latency.irs"
    "Razor Surround ((48k Z-Edition)) 7.Stereo +100 Bass Low Latency.irs"
    "Waves MaxxAudio ((Z-Edition)) AudioWizard 1.Music Low Latency.irs"
    "Waves MaxxAudio ((Z-Edition)) AudioWizard 1.Music.irs"
  ];

  presetFiles = map (name: {
    name = "easyeffects/output/${name}";
    value.source = "${presets}/${name}";
  }) presetNames;

  impulseResponseFiles = map (name: {
    name = "easyeffects/irs/${name}";
    value.source = "${presets}/irs/${name}";
  }) impulseResponses;
in
{
  xdg.dataFile = lib.listToAttrs (
    presetFiles
    ++ [
      {
        name = "easyeffects/output/Laptop.json";
        value.source = laptopPreset;
      }
    ]
    ++ impulseResponseFiles
  );
}
