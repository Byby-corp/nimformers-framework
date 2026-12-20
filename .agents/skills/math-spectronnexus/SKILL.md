---
name: math-spectronnexus
description: Solves exact discrete mathematics with the Math SpectronNexus MCP server, including hard math problems and independent verification of math implemented in code. Trigger on integer sequences and counting problems (find a formula, guess a recurrence, a(10^18) mod p), OEIS identification, constant recognition, identity or inequality checks, CRT, exact roots, finite-field linear algebra, polynomial gcd or factorization mod p, max flow, linear extensions, exact arithmetic, Mathlib theorem lookup, and cross-checking code calculations against an exact oracle. Also use for FrontierMath-style problems that end in one exact number.
---

# Math SpectronNexus

The `math-spectronnexus` MCP server exposes 21 exact-math tools in DeepSeek
Harness. Every tool is named `mcp__math-spectronnexus__<tool>`, for example
`mcp__math-spectronnexus__calculate`. Compute with these tools instead of
trusting an unchecked formula of your own. The server also sends its detailed
tool guide as MCP instructions and as the `math_spectronnexus_guide` prompt.

## Hard math and verifying math in code

Use this server for hard or error-prone math problems: large exact arithmetic,
counting and recurrences, far terms, finite-field linear algebra, polynomial
work, roots, CRT, and constant identification. Do not approximate these by
hand when the exact tools can compute them.

The server is also an exact oracle for mathematics implemented in code. When
code computes a formula, recurrence, coefficient, matrix result, finite-field
value, root, constant, or sequence term, run the same operation through the
matching `mcp__math-spectronnexus__*` tool and compare the code output with the
server's answer and certificate. Leave `include_certificate` enabled (its
default) when checking results so the witness is available. If the values
disagree, treat the code as suspect on that input until the difference is
explained, and report both results. Check a few small hand-verifiable inputs
plus representative and edge cases (use `calculate` or `search_counterexample`
to generate expected values); for loops over terms or indices, check several
selected points rather than only one. The server is exact for the checked
operations, but any extrapolated sequence direction still needs a proof as
noted under reading status.

## Sequence or counting problems

1. Generate 20-40 small terms (minimum 8) with
   `mcp__math-spectronnexus__calculate` loops (`sum`, `prod`, `count`,
   `binomial`, `totient`, `mobius`, `sigma`, `powmod`, `isprime`). Record the
   first index as `offset`.
2. Use `mcp__math-spectronnexus__oeis_lookup` with 6+ terms. A match is
   evidence; check the definition.
3. Use `mcp__math-spectronnexus__explore_sequence` with `terms`, `offset`, and
   your guesses as `claims` (expressions in `n`, refuted with a
   counterexample). It finds polynomials, linear/holonomic recurrences,
   algebraic generating functions, multiplicative, binary (a(2n), a(2n+1)) and
   self-referential relations, also after transforms.
   `target: {index, modulus}` or `{index, exact: true}` evaluates one far term.
   `search.order` names the order found, and `program`, when present, lists
   the tool chain used.
4. Use `mcp__math-spectronnexus__research_sequence` with `terms` or
   `generator` and `question: {index, modulus?}` to plan the far-term route
   (direct, CRT over factors, exact, many primes) and check extra primes. Read
   `answer`, `status`, `direction`, `solution`.
5. A direction held on unseen terms modulo three primes is still not proved.
   Say so; prove it or cite `mcp__math-spectronnexus__search_theorems` when
   certainty matters.

## Reading status

- `extrapolation_from_conjectured_direction`: checked, not proved.
- Evidence `holds_with_few_spare_terms` or
  `fits_every_term_and_predicts_integers`: short-data fit; add terms and rerun
  when possible.
- `extrapolation_from_oeis_terms`, `oeis_stored_value`: valid only if the OEIS
  entry is your sequence with the same offset. `oeis_candidates` disagree;
  check.
- `no_answer`: more terms, another offset, or a related quantity.
- `target.status: not_evaluated` states why.

## Tool map

- `mcp__math-spectronnexus__calculate`: exact scalars, matrices, loops;
  `prime` for a prime field (p <= 65521). Values grow past 64 bits (BigInt,
  Karatsuba): factorial up to 10^6, big `mod`/`gcd`/`div`/`powmod`/`isprime`,
  exact det of fraction matrices.
- `mcp__math-spectronnexus__search_counterexample`: test `predicate` or
  `left` = `right` on an integer grid, `variables: {n: [1, 200]}`, up to
  2,000,000 cases.
- `mcp__math-spectronnexus__chinese_remainder`: up to 100,000 residues,
  moduli of any size; `symmetric` for the value nearest 0.
- `mcp__math-spectronnexus__nth_root`: real k-th root to `digits` with a
  bracket, or all roots mod p.
- `mcp__math-spectronnexus__identify_constant`: closed form from 40+ digits,
  optional `basis` (`pi^2`, `log2`, `zeta3`, ...) or `algebraic_degree`.
- `mcp__math-spectronnexus__constant_digits`: up to 3,000 digits of pi, e,
  gamma, catalan, zetaN, logN, sqrtN expressions.
- `mcp__math-spectronnexus__recurrence_term`,
  `mcp__math-spectronnexus__weighted_walk_count`: huge indices (100,000
  digits) mod p.
- `mcp__math-spectronnexus__finite_field_rank`,
  `mcp__math-spectronnexus__finite_field_linear_system`,
  `mcp__math-spectronnexus__matrix_determinant`,
  `mcp__math-spectronnexus__matrix_inverse`,
  `mcp__math-spectronnexus__matrix_multiply`: linear algebra with witnesses.
- `mcp__math-spectronnexus__finite_field_polynomial_gcd`,
  `mcp__math-spectronnexus__factor_polynomial`: coefficients ascending.
- `mcp__math-spectronnexus__max_flow` (min-cut certificate),
  `mcp__math-spectronnexus__count_linear_extensions`.
- `mcp__math-spectronnexus__search_theorems`: Mathlib by Loogle `pattern`
  (`"Nat.choose _ _ = _"`) or plain `query`; network.
- `mcp__math-spectronnexus__oeis_lookup`: local offline OEIS; `terms` (3+,
  preferably 6+) or `anumber`.
- `mcp__math-spectronnexus__explore_sequence`,
  `mcp__math-spectronnexus__research_sequence`: sequence structure and far
  terms (workflow above).

Every tool accepts `include_certificate: false` to keep replies short.

## Limits

8-5,000 terms. Holonomic order <= 5, degree <= 6. `index` and `modulus` may be
decimal strings of any size; the tool climbs tiers (residues, exact, big
Kitamasa, CRT over prime power parts with Pollard rho and ECM) and names one
in `tier`. Exact holonomic terms reach 10^7; mod a prime in [2^20, 2^62) any
term below the prime. Self-referential targets and Euler/binomial paths reach
2,000,000 mod a prime < 2^62 (20,000 otherwise, 2,000 exact). Past the
modulus: order one mod p <= 4*10^12 or any p^k (2^64, 10^30), a leading
coefficient with no root mod p (derangements), Berlekamp-Massey for p <= 65,536,
periods, the Lucas property, constant terms CT[P^n Q] and
b(n) - mu b(n-1) = CT[P^n Q] (Motzkin, Fine mod any p^k <= 2^21) and binomial
sums such as Apery (p^k <= 2^22). Fitted forms are checked, not proved; `via`
says so. Otherwise `no_answer`, never a guess. Values over 200,000 digits come
back summarized; ask for a modulus.

## If the tools are unavailable

Enable the Math SpectronNexus MCP connection in the client you use: on DeepSeek
Harness enable the bundle at `plugins/plugin-dsh` (**Math SpectronNexus MCP**);
on Claude Code or Codex register the local stdio server (check `/mcp` in Claude
Code). The server is `test/math_spectronnexus/nimcache/math_spectronnexus mcp`
with `test/math_spectronnexus/models/sequence_program.nimq`. Build with
`make -C test/math_spectronnexus build`; the model is downloaded by the root
Makefile `download-models` target (or its curl command). Start a new session
after rebuilding the binary so the MCP client launches the new server.
