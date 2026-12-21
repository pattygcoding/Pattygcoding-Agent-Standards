# User Input → Shell: Never Build Commands as Strings

Rules for any code that runs an external program, CLI, or script — including when part of the input comes from a user (form field, filename, query param, LLM output, webhook payload, CSV cell). Shell injection is one of the few bugs that is instantly remote code execution; treat it like SQL injection with a bigger blast radius (the process runs with your app's env, files, tokens, and network).

**Enforcement:** `test` / `ci` (grep) / `review`.

## The rule

**Pass user input as arguments, never as part of a command string.** There is no reliable way to "escape" arbitrary input into a shell command line — quoting differs across shells, platforms, and encodings (`$(...)`, backticks, `;`, `|`, `&&`, newlines, `%`, `!`, globs, leading `-`, `\0`, Windows `cmd` `^`/`&`...). Whitelist the command, pass arguments in an argv array, and add `--` / validate values.

### Node.js (`child_process`)

```js
// NEVER — shell parses the string; user input can run anything
exec(`convert ${req.body.file} -resize 50% out.png`);
spawn(`git log --author=${user}`, { shell: true });
execSync("ls " + dir, { shell: true });

// YES — argv array, no shell
import { execFile, spawn } from 'node:child_process';
import { promisify } from 'node:util';
const execFileAsync = promisify(execFile);

await execFileAsync('convert', [inputPath, '-resize', '50%', outPath], {
  timeout: 10_000,
  maxBuffer: 10 * 1024 * 1024,
  env: { PATH: process.env.PATH, HOME: tmpDir }, // minimal env, no secrets
});
// spawn: spawn('git', ['log', `--author=${user}`], { shell: false })
// pass args as separate array items; NEVER { shell: true }; never exec()/execSync() with user data.
```

- **`exec`/`execSync` with any user data is banned** — they always go through a shell. Even `execFile` with `shell: true` is banned.
- Validate the command itself against a fixed allowlist (`{ convert: ['-resize'], ffmpeg: [...], git: [...] }`) — never let the user pick the binary or arbitrary flags.
- **Arguments starting with `-`** can be parsed as flags (`--config`, `-o`, `--upload-pack=...`, git `--exec`). Insert `--` before positional args where the tool supports it, and reject values starting with `-` for names/refs (`/^[A-Za-z0-9._-]+$/` or prefix paths with `./`). Reject control chars, NUL, newlines; normalize (Unicode/NFKC) before validating.
- **Paths:** resolve against an allowed base dir, `path.resolve` then verify `resolved.startsWith(baseDir + path.sep)`, use `realpath` to defeat symlinks, reject `..` and absolute paths from user input. Don't pass temp filenames derived from user names either — generate them.
- **Templates/args**: some CLIs accept `@file`/response files or `--opt=value`; pass explicit `--key`, `value` pairs or `--key=value`, not a single interpolated string.
- Set `timeout`, `maxBuffer`, `cwd` (to a safe dir), `env` (minimal: `PATH`, locale, temp dirs — never full `process.env` with tokens/keys if the child doesn't need them), and `stdio` appropriately; never pipe user-controlled content into stdin of an interactive shell.
- Use the **library/API** instead of the CLI where one exists (sharp instead of ImageMagick, `execa` only as a convenience around `spawn` with array args, `pdf-lib`/`puppeteer` instead of shelling to converters). Every CLI dependency you shell out to is a command-injection surface and a supply-chain surface (`security/supply-chain.md`).

### Python / Go / other

```python
# NEVER
os.system(f"ffmpeg -i {user_file} out.mp4")
subprocess.run(f"git log --author={user}", shell=True)

# YES
subprocess.run(["ffmpeg", "-i", input_path, "out.mp4"],
               shell=False, check=True, timeout=10, cwd=workdir,
               env={"PATH": os.environ["PATH"]})
```

```go
// YES
cmd := exec.CommandContext(ctx, "git", "log", "--author="+user) // array args, no shell
```

- `shell=True`, `os.system`, `os.popen`, `commands.getoutput`, backticks/command substitution, `bash -c "..."` with interpolation, and `eval`/`exec` on input are all banned.
- If a shell pipeline is genuinely required (e.g. `jq`), put it in a **fixed script file** and pass data via argv/stdin/env — never interpolate into the script text; prefer doing the work in your language.
- Never run as root; run child processes as a low-privilege user/container, with read-only filesystem mounts where possible (`ops/README.md`).
- Filename/extension checks are not a substitute for argv-array execution; they are complementary (`security/file-uploads.md`).

### "Safe" contexts that are not safe

- **LLM/tool-calling**: model output is untrusted user input. A shell tool must take structured args (command ID from allowlist + validated params), never free-form command strings; treat prompt injection as command injection (`ai/llm-features.md`).
- **Webhooks/CI/CD configs**: a repo field (`branch`, `tag`, `author`) used in a shell command in a workflow or deploy script is the same bug — pass via `env:`/`args` and quote in YAML carefully; avoid `${{ github.event.* }}` inside `run:` (`git-and-ci/README.md`).
- **Cron/queue jobs** built from user-named keys, "run this script" admin tools, PDF/audio converters, git wrappers, ffmpeg filters, `pandoc`, `zbar`, OCR, image processing, `curl`/`wget` with user URLs (also SSRF — `security/injection.md`), backup/rsync scripts, log viewers (`grep`/`tail` on user paths), and `npm`/`pip` install by name (dependency confusion).
- Shell metacharacters don't disappear because you wrapped the value in single quotes in JS template literal — the string is still parsed by the shell. Only argv arrays remove the shell.

## Detection and tests

- **Grep** in review/CI for `child_process` `exec|execSync`, `shell:\s*true`, `os.system`, `os.popen`, `subprocess.*shell\s*=\s*True`, `exec.Command\(.*sh.*-c`, `eval\(`, template literals passed to a process launcher (`exec(\``), and `run: ${{` patterns in workflows. (Pair with a proper SAST linter — `eslint-plugin-security`, `semgrep` `javascript.lang.security.audit.detect-non-literal-command-injection`.)
- **Unit tests with hostile payloads**: for every command wrapper, pass `; touch /tmp/pwned`, `$(whoami)`, `` `id` ``, `&& echo x`, a newline, `"foo;rm -rf /"`, `--help`, `../../etc/passwd`, a NUL byte/`%00`, and a leading `-` value; assert the process is invoked with exactly the expected argv (inject a `spawn`/`run` stub) and that no shell runs (e.g. a payload like `; touch <tmp>` creates no file). Test Windows-style quoting payloads only on the platform that runs there — don't claim cross-platform safety from POSIX tests.
- **Allowlist tests**: unsupported binary, unknown flag, path outside base dir, symlink escaping base dir (realpath), overlong input, non-UTF8/Unicode-normalisation tricks all rejected with a 4xx/validation error before spawning.
- **Timeout/output caps tests:** child that hangs is killed at timeout; huge output hits `maxBuffer` and fails cleanly; stderr is not leaked to the user raw.
- **Static check:** make the grep part of `configs/ci-policy-check.sh` for repos that spawn processes; flag every call site for review even if it looks constant — constant today can become a parameter tomorrow.

## Common pitfalls

- `exec(\`cmd ${arg}\`)` with "sanitised" input (removing `;` still allows `$()`, `|`, newlines, `\n` on Windows, or `--flag` injection).
- `spawn(cmd, args, { shell: true })` "so pipes work" — restores full shell parsing.
- Letting the user choose the command or arbitrary flags ("run any ffmpeg filter", custom `git` args) — allowlist flags, never pass through.
- Validating the filename but using the raw body field for the command; TOCTOU: validating a path then reusing the pre-realpath string.
- Building shell scripts by concatenating variables (`bash -c "git log " + args`), or writing user data into a temp `.sh`/`.bat` and executing it.
- Inheriting full `process.env` into a child that only needs `PATH` — leaks DB URLs/tokens to anything that goes wrong (and to the child's own logging).
- No timeout/maxBuffer → a hung or chatty child becomes a DoS (`security/ddos.md`).
- Windows vs POSIX differences (`cmd.exe` metacharacters, quoting) ignored; "it's safe on Linux" isn't safe everywhere you deploy.
- Depending on a CLI for a task that has a maintained library — unnecessary attack surface and operational failure.
- Running in CI with `${{ github.event.pull_request.title }}` inside `run:` — the same injection through a different door.

## Checklist

- [ ] No user/LLM/webhook/repo input ever appears in a shell command string; process launchers use argv arrays with `shell: false`.
- [ ] No `exec`/`execSync`/`os.system`/`shell=True`/`eval` with any dynamic value; grep/SAST enforced in CI.
- [ ] Command + flags from a fixed allowlist; binary never user-chosen; `--` / leading-`-` and control-char/NUL validation applied.
- [ ] Paths resolved + confined under an allowed base dir (realpath, symlink-safe); no `..`/absolute user paths; temp names generated.
- [ ] Wrapper takes structured args (not free-form strings); library used where one exists instead of shelling out.
- [ ] Child `env` minimal, `cwd` fixed, `timeout` + `maxBuffer` set, output size capped, child run unprivileged; errors don't leak stderr internals.
- [ ] Tests: hostile-payload argv/assert-no-shell test per wrapper, allowlist rejections, symlink/path escape, timeout/maxBuffer, injection payloads on CI workflow `run:` blocks.
- [ ] LLM tool / agent shell tools expose only allowlisted structured operations, never a raw command string.
