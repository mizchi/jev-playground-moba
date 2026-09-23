# This repository's own checks, as a task graph.
#
# Split from mizchi/jev-playground's justfile together with the MOBA code: the
# recipes below are the ones that read moba/, moba5/, cmd/moba*/, lib/ or
# report/, plus the two doc checks. Two ways to use it:
#
#   just ci                  run everything (the recipes below, in order)
#   just test-moba5          or any single check, prerequisites included
#
#   # @inputs   the files the recipe actually reads
#
# Requires the MoonBit toolchain (`moon`, 0.1.20260915+) and `node` for the
# doc checks. Nothing here needs an API key: the `replay` recipes re-derive the
# reports' numbers from the rules and from committed answers.

# ---------------------------------------------------------------- prerequisites

# @inputs: moon.mod
# Fetch the MoonBit dependencies named in moon.mod
moon-deps:
    moon update

# @inputs: lib/** cmd/** moba/** moba5/** report/** moon.mod
# Compile every MoonBit package to a native binary
moon-build: moon-deps
    moon build --target native

# ---------------------------------------------------------------- MoonBit checks

# @inputs: lib/** cmd/** moba/** moba5/** report/** moon.mod
# Type-check every MoonBit package without producing a binary
moon-check: moon-deps
    moon check --target native

# @inputs: lib/**
# Run the API client's tests, including the wire-format ones
test-lib: moon-deps
    moon test --target native -p lib

# @inputs: moba/**
# Run the 3v3 MOBA's combat and rules tests. By path, not `-p moba`: the
# package flag matched moba5 and the rest too and ran 151 tests, not 7
test-moba: moon-deps
    moon test --target native moba

# @inputs: moba5/**
# Run the 5v5 MOBA's rules, map-symmetry and benchmark-integrity tests
test-moba5: moon-deps
    moon test --target native -p moba5

# @inputs: moba5/** cmd/moba5/**
# Re-derive docs/56's benchmark suite and the heuristic floor's score, no API
replay-moba5-bench: moon-build
    moon run --target native cmd/moba5 -- --bench --dry

# @inputs: moba5/** cmd/moba5/**
# Re-derive docs/56's two composition tables (teamfights and whole games), no API
replay-moba5-comps: moon-build
    moon run --target native cmd/moba5 -- --arena
    moon run --target native cmd/moba5 -- --tournament

# @inputs: moba5/** cmd/moba5/** moba5/runs/**
# Re-derive TODO §1.12 items 1 and 3: the fight and retreat truths side by
# side, and the recorded run laid over them, no API
replay-moba5-coherence: moon-build
    moon run --target native cmd/moba5 -- --coherence --from-answers moba5/runs/wording.jsonl

# @inputs: moba5/** cmd/moba5/** moba5/runs/**
# Re-derive TODO §1.12 item 2 from the recorded answers: the retreat question
# as two options and as three, and then the three options described four ways
replay-moba5-wording: moon-build
    moon run --target native cmd/moba5 -- --from-answers moba5/runs/wording.jsonl
    moon run --target native cmd/moba5 -- --from-answers moba5/runs/descriptions.jsonl

# @inputs: moba5/** cmd/moba5/** moba5/runs/**
# Re-mark docs/56's recorded benchmark run (165 questions x 5) against today's
# truths and today's floor, no API. Fails if any recorded answer no longer
# matches the question the suite asks
replay-moba5-bench-answers: moon-build
    moon run --target native cmd/moba5 -- --bench --from-answers moba5/runs/bench.jsonl

# @inputs: moba5/** cmd/moba5/**
# Re-derive docs/64's audit of the rules as played: where the gold and the
# experience come from, when levels and items arrive, how many towers fall, and
# the champions' curves by level and build, no API
replay-moba5-audit: moon-build
    moon run --target native cmd/moba5 -- --audit

# ---------------------------------------------------------------- doc checks

# @inputs: docs/** README.md
# Check every docs/NN-*.md#anchor still points at a heading that exists
check-doc-anchors:
    node scripts/check-doc-anchors.mjs

# @inputs: **/*.md
# Every relative Markdown link and heading anchor across the repository
check-links:
    node scripts/check-doc-links.mjs

# ---------------------------------------------------------------- everything

ci: moon-check test-lib test-moba test-moba5 replay-moba5-bench replay-moba5-comps replay-moba5-coherence replay-moba5-wording replay-moba5-bench-answers replay-moba5-audit check-doc-anchors check-links
