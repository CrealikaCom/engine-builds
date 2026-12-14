# Crealika engine builds

Prebuilt servers of open-source AI engines for [Crealika Desktop](https://github.com/CrealikaCom):
the launcher downloads them, checks their SHA-256 and runs one shared process for all local
services. This repository holds only the build recipes; the engines belong to their authors.

We build an engine here only when its own releases do not fit:

| Engine | What we build | Why |
| --- | --- | --- |
| [stable-diffusion.cpp](https://github.com/leejet/stable-diffusion.cpp) | Linux x64: CPU, Vulkan; macOS arm64: Metal | Upstream Linux builds need glibc 2.43, which only the newest distributions have, and upstream macOS builds target the newest macOS. Windows builds are used from upstream as they are. |
| [whisper.cpp](https://github.com/ggml-org/whisper.cpp) | Linux x64 and Windows x64: CPU; macOS arm64: Metal | Upstream `whisper-server` has no API key and allows requests from any web page. We add `--api-key` (see [the patch](engines/whisper/patches/0001-server-api-key.patch)). |
| [audio.cpp](https://github.com/0xShug0/audio.cpp) | Linux x64 and Windows x64: CPU, Vulkan; macOS arm64: Metal; only the Qwen3-TTS and Higgs Audio v3 families | Upstream `audiocpp_server` has no API key, and its routes can load models and read folders. We add `--api-key`, and `--model` to serve one GGUF without a config file (see [the patch](engines/audio/patches/0001-server-api-key-and-model.patch)). |
| [acestep.cpp](https://github.com/ServeurpersoCom/acestep.cpp) | Linux x64 and Windows x64: CPU, Vulkan; macOS arm64: Metal; the command-line tools `ace-lm`, `ace-synth` and `mp3-codec` | Upstream has no releases. A service runs the tools directly, so there is no server and no API key. |
| [yue2.cpp](https://github.com/ServeurpersoCom/yue2.cpp) | Linux x64 and Windows x64: CPU, Vulkan; macOS arm64: Metal; the command-line tool `yue-synth` | Upstream has no releases. A service runs the tool directly, so there is no server and no API key. |
| [audio.cpp](https://github.com/0xShug0/audio.cpp) for Magenta RealTime 3 (engine `magenta`) | Linux x64 and Windows x64: CPU, Vulkan; macOS arm64: Metal; the command-line tool `audiocpp_cli` with only the Magenta RealTime 3 family | Upstream releases carry every model family, with their licenses (eSpeak NG is GPL), and Magenta RealTime 3 is newer than the last release. Music runs the tool directly, so there is no server and no API key. |
| [audio.cpp](https://github.com/0xShug0/audio.cpp) for [ACE Music](https://acemusic.ai) V1 Flash (engine `ace-music`) | Linux x64 and Windows x64: CPU, Vulkan; macOS arm64: Metal; the command-line tool `audiocpp_cli` with only the ACE Music V1 Flash family | Upstream releases carry every model family, with their licenses (eSpeak NG is GPL). It is apart from `magenta`, so either can be updated alone. |

llama.cpp is used from its upstream releases.

## Releases

Each release is tagged `<engine>-<version>`, for example `whisper-b5907`, and holds one archive
per target, named `<engine>-<version>-<os>-<arch>-<accelerator>.tar.gz` (`.zip` for Windows),
plus `SHA256SUMS`. A rebuild of the same upstream version gets a suffix: `whisper-b5907-2`. An
archive has one top folder with:

- the server (`sd-server`, `whisper-server`, `audiocpp_server`) or the tools (`ace-lm`,
  `ace-synth`, `yue-synth`, `audiocpp_cli`), and the libraries they load;
- the license files of the engine and the libraries it includes;
- `BUILD.txt`: the exact upstream commit, the patches applied and the workflow run that built it.

Linux builds are made on Ubuntu 22.04 and need glibc 2.35 or newer: Ubuntu 22.04, Debian 12,
Fedora 36 and later. The build fails if any file needs a newer glibc.

macOS builds are for Apple Silicon and need macOS 13.3 or newer. Each program is self-contained, with
the Metal shaders built in. They are tested on the CPU only: the runners have no real Apple GPU.

Every server build is started with an API key and checked before it is packed: it must answer, refuse
requests without the key or with a wrong one, refuse requests from web pages, and work with the
key (whisper.cpp also transcribes a sample). For acestep.cpp, `ace-lm` and `ace-synth`
must start and find their compute libraries, and the CPU and macOS builds generate a short track. `yue-synth` of yue2.cpp is checked the same way. `audiocpp_cli` of the `magenta` engine must list its devices and the Magenta RealTime 3 family, and the CPU and macOS builds make two seconds of music and a bass part for them. The `ace-music` engine is checked the same way for the ACE Music V1 Flash family; only its CPU builds make music, two seconds with lyrics and two without.

## Layout

| Path | Purpose |
| --- | --- |
| `engines/<engine>/source.json` | Upstream repository, pinned commit and version |
| `engines/<engine>/patches/*.patch` | Patches applied in name order |
| `.github/workflows/<engine>.yml` | Build, check and release |
| `scripts/` | Shared steps: reading the pin, applying patches, the glibc and macOS checks, the smoke test, packing |

## Updating an engine

1. Change `version` and `commit` (the full hash) in `engines/<engine>/source.json`.
2. Check that the patches still apply. Push to `main`: the workflow builds and tests every
   target without publishing.
3. Tag the commit `<engine>-<version>` and push the tag. The workflow builds again and publishes
   the release.
4. Point the engine catalog of Crealika Desktop at the new archives.

## License

The build recipes are licensed under the [Apache License 2.0](LICENSE). The engines keep their
own licenses (MIT, Apache-2.0), included in every archive. The patches are offered under the license of the
engine they change. See [NOTICE](NOTICE) and [TRADEMARKS.md](TRADEMARKS.md).
