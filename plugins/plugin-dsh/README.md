# Math SpectronNexus MCP

Configuration-only DeepSeek Harness bundle that connects the repository's local
Math SpectronNexus stdio MCP server. The server exposes 21 exact-math tools as
`mcp__math-spectronnexus__<tool>`, including `calculate`, `explore_sequence`,
`research_sequence`, `oeis_lookup`, `search_counterexample`, finite-field
linear algebra, polynomial tools, `max_flow`, `count_linear_extensions`, and
`search_theorems`.

## What it runs

The bundle inserts one `@deepseek-ai/dsh-mcp-client` row:

- Server name: `math-spectronnexus`
- Transport: `stdio`
- Command: `test/math_spectronnexus/nimcache/math_spectronnexus`
- Arguments: `mcp --program-checkpoint=test/math_spectronnexus/models/sequence_program.nimq`
- Working directory: the repository root
- Tool-call timeout: 300 seconds
- Startup timeout: 60 seconds
- `failOnStartupError: true`, so a missing binary or model fails activation instead of silently exposing no tools

The server loads `sequence_program.nimq` to guide `explore_sequence`; the
policy does not change `research_sequence` routes. On macOS the compiler
default backend is Metal; on Linux it is Vulkan.

## Prerequisites

Build the native binary and download the model from the repository root:

```sh
make -C test/math_spectronnexus build
curl -fL --retry 3 -C - \
  https://huggingface.co/bobbydeveloper2014/Math-SpectronNexus/resolve/main/sequence_program.nimq \
  -o test/math_spectronnexus/models/sequence_program.nimq
```

The same model download is part of the root Makefile `download-models` target.
The paths in `cordis.patch.yml` are absolute because the profile launches the
server outside the workspace; update them if this checkout moves.

## Skill and troubleshooting

The shared project skill is `.agents/skills/math-spectronnexus/SKILL.md`
(linked from `.claude/skills/math-spectronnexus/SKILL.md` for Claude Code); it
maps all 21 qualified tool names, the sequence workflow, and how to use the
server to verify math in code. The server also sends its compiled
`test/math_spectronnexus/SKILL.md` as MCP instructions.

If the `mcp__math-spectronnexus__*` tools are unavailable, confirm the bundle is
enabled as **Math SpectronNexus MCP** in Plugins, confirm the binary exists
(rebuild it after source changes), and start a new session after rebuilding so
the MCP client launches the new process. The server also supports optional
`--explorer-checkpoint`, `--planner-checkpoint`, and `--checkpoint` arguments
when those files exist.
