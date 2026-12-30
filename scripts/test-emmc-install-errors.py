#!/usr/bin/env python3
"""Run each eMMC board's install and golden-restore environment with fake
device commands and inject write failures.

A write to an eMMC boot partition that fails, or that the card drops while
U-Boot reports success, must stop the chain even though the switch back to the
user area succeeds. A failed cfgstage erase must not be reported as a finished
install. A failed golden restore must say so and stop instead of booting or
resetting. Host sh checks the command flow and what the user is told; it does
not emulate U-Boot or an eMMC.
"""
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import tempfile

BUILD = Path(__file__).resolve().parents[1]

# Archetype 1 installs the eMMC from the NAND environment's emmc_init and tells
# the user the result with LEDs only: (lit after success, lit after failure).
TEMPLATE_BOARDS = {
    "bpi-r3": (set(), {"blue:status"}),
    "bpi-r4": (set(), {"blue:status"}),
    "bpi-r4-lite": (set(), {"blue:status"}),
    "bpi-r4-pro": (set(), {"err"}),
    "bpi-r4-pro-4e": (set(), {"err"}),
}
# Archetype 2 installs from emmc_install, which prints the result and lights
# the power LED on success only.
HAND_BOARDS = ["bpi-r3-mini", "bpi-r4-mini"]
# LEDs lit after a failed golden restore: the board's failed-install state.
RESTORE_FAILED = dict({board: failed for board, (_, failed) in TEMPLATE_BOARDS.items()},
                      **{board: set() for board in HAND_BOARDS})

HARNESS = r'''
set -f
log() { printf '%s\n' "$*" >> "$TRACE"; }
bootpart=0
stored_1=old
stored_2=old
setenv() { name=$1; shift; eval "$name=\$*"; }
setexpr() { eval "$1=\$(printf '%x' \$((0x${2#0x} $3 0x${4#0x})))"; }
run() { for command in "$@"; do "$command" || return $?; done; }
test() {
    if [ "$2" = -le ] || [ "$2" = -ge ]; then [ $(($1)) "$2" $(($3)) ]; else command test "$@"; fi
}
led() { log "led $1 $2"; }
button() { [ "$BUTTON" = 1 ]; }
usb() { :; }
fatload() { return 1; }
reset() { log reset; exit 0; }
bootm() { log bootm; return 1; }
saveenv() { log saveenv; }
env() { [ "$1" != exists ]; }
iminfo() { :; }
imszb() { eval "$2=12ab0"; }
ubi() { :; }
part() {
    case "$4" in
        production)   start=10000;  size=e0000 ;;
        production_b) start=f0000;  size=e0000 ;;
        cfgstage)     [ "$CASE" != no_cfgstage ] || return 1
                      start=1d0000; size=10000 ;;
        *) exit 90 ;;
    esac
    if [ "$1" = start ]; then eval "$5=$start"; else eval "$5=$size"; fi
}
# A boot area remembers what was last really written to it; cmp_b compares the
# last read with the buffer that should have been written.
cmp_b() { log "cmp"; [ "$readback" = "$1" ]; }
mmc() {
    case "$1" in
        dev|bootbus|rescan) return 0 ;;
        partconf)
            log "partconf $5"
            if [ "$5" = 0 ]; then
                [ "$CASE" != switch_back_fails ] || return 1
            fi
            bootpart=$5 ;;
        erase)
            log "erase part=$bootpart $2 $3"
            [ "$CASE" != boot0_erase_fails ] || [ "$bootpart" != 1 ] || return 1
            [ "$CASE" != cfgstage_erase_fails ] || [ "$2" != 0x1d0000 ] || return 1 ;;
        write)
            log "write part=$bootpart $3 $4"
            [ "$CASE" != boot0_write_fails ] || [ "$bootpart" != 1 ] || return 1
            [ "$CASE" != boot1_write_fails ] || [ "$bootpart" != 2 ] || return 1
            [ "$CASE" != boot0_write_dropped ] || [ "$bootpart" != 1 ] || return 0
            [ "$CASE" != boot1_write_dropped ] || [ "$bootpart" != 2 ] || return 0
            [ "$bootpart" = 0 ] || eval "stored_$bootpart=\$2" ;;
        read)
            log "read part=$bootpart $3 $4"
            [ "$bootpart" = 0 ] || eval "readback=\$stored_$bootpart" ;;
        *) exit 91 ;;
    esac
}
'''

BOOT_AREA_CASES = ("boot0_write_fails", "boot0_erase_fails", "boot0_write_dropped")


def environments(root):
    """Yield (board, medium, text) for the patched environment files."""
    name = re.compile(r"^\+\+\+ b/defenvs/(\S+_(emmc|snand)_env)$", re.M)
    for board in list(TEMPLATE_BOARDS) + HAND_BOARDS:
        tree = root / board
        (tree / "defenvs").mkdir(parents=True)
        for pristine in (BUILD / "env-templates/pristine").iterdir():
            shutil.copy2(pristine, tree / "defenvs" / pristine.name)
        media = {}
        for patch in sorted((BUILD / "patches" / board / "uboot").glob("*.patch")):
            text = patch.read_text()
            touched = name.findall(text)
            if not touched:
                continue
            for file, medium in touched:
                media[medium] = tree / "defenvs" / file
                # A board patch that adds the file replaces the vendored copy.
                if re.search(r"^--- /dev/null\n\+\+\+ b/defenvs/" + re.escape(file) + "$", text, re.M):
                    media[medium].unlink(missing_ok=True)
            subprocess.run(["git", "apply", "--include=defenvs/*_emmc_env",
                            "--include=defenvs/*_snand_env", str(patch)], cwd=tree, check=True)
        assert set(media) == {"emmc", "snand"}, (board, sorted(media))
        for medium, path in sorted(media.items()):
            yield board, medium, path.read_text()


def variables(text):
    return dict(line.split("=", 1) for line in text.splitlines() if "=" in line)


def script(text, entry):
    """Turn the commands reachable from entry into sh functions, the rest into variables."""
    entries = variables(text)
    reach, todo = set(), [entry]
    while todo:
        name = todo.pop()
        if name in reach:
            continue
        reach.add(name)
        todo += [n for n in re.findall(r"\brun ((?:\w+ ?)+)", entries[name]) for n in n.split()
                 if n in entries]
    out = []
    for key, value in entries.items():
        if key in reach:
            # hush accepts an empty "then" and dots in command names; sh does not.
            value = value.replace(" then else ", " then : ; else ").replace("cmp.b ", "cmp_b ")
            out.append(f"{key}() {{ {value} ; }}")
        elif re.fullmatch(r"\w+", key):
            out.append(f"{key}={shlex.quote(value)}")
    return HARNESS + "\n".join(out) + f"\n{entry}\n"


def run(text, entry, case, tmp, button=0):
    trace = tmp / "trace"
    trace.write_text("")
    result = subprocess.run(["sh", "-c", script(text, entry)], capture_output=True, text=True,
                            env={"CASE": case, "BUTTON": str(button), "TRACE": str(trace),
                                 "PATH": "/usr/bin:/bin"})
    assert result.returncode in (0, 1), (entry, case, result.returncode, result.stderr)
    return result.stdout, trace.read_text().splitlines()


def user_area(trace):
    return [line for line in trace if re.match(r"(erase|write) part=0 ", line)]


def device(trace):
    return [line for line in trace if not line.startswith(("led ", "reset", "cmp"))]


def lit(trace):
    state = {}
    for line in trace:
        if line.startswith("led "):
            _, name, value = line.split()
            state[name] = value
    return {name for name, value in state.items() if value == "on"}


def check_install(board, text, tmp):
    """The NAND side's real bootcmd: no USB image, so it installs the eMMC."""
    where = f"{board} snand bootcmd"
    power = variables(text)["bootled_pwr"]

    def finished(out, trace):
        """What the user is told: True for success, False for failure."""
        if board in TEMPLATE_BOARDS:
            ok, failed = TEMPLATE_BOARDS[board]
            assert lit(trace) in (ok, failed), (where, lit(trace))
            return lit(trace) == ok
        said = ("** eMMC OK" in out, "** eMMC INSTALL FAILED **" in out)
        assert said in ((True, False), (False, True)), (where, out)
        assert lit(trace) == ({power} if said[0] else set()), (where, lit(trace))
        return said[0]

    out, trace = run(text, "bootcmd", "ok", tmp)
    assert finished(out, trace), (where, "ok", out)
    start = trace.index("write part=1 0x0 0x400")
    assert trace[start + 1:start + 3] == ["read part=1 0x0 0x400", "cmp"], (where, trace)
    writes = [line for line in user_area(trace) if line.startswith("write")]
    # FIP, GPT header and two slots. Archetype 2's install leaves the
    # environment area erased; archetype 1 also writes its two copies.
    assert len(writes) == (4 if board in HAND_BOARDS else 6), (where, writes)
    assert "erase part=0 0x1d0000 0x10000" in trace, where

    for case in BOOT_AREA_CASES:
        out, trace = run(text, "bootcmd", case, tmp)
        assert not finished(out, trace), (where, case, out)
        assert device(trace)[-1] == "partconf 0", (where, case, trace)
        assert not user_area(trace), (where, case, trace)

    out, trace = run(text, "bootcmd", "switch_back_fails", tmp)
    assert not finished(out, trace), (where, "switch_back_fails", out)
    assert not user_area(trace), (where, trace)

    for case in ("cfgstage_erase_fails", "no_cfgstage"):
        out, trace = run(text, "bootcmd", case, tmp)
        assert not finished(out, trace), (where, case, out)
        assert "*** cfgstage not erased ***" in out, (where, case, out)

    if "en8811h-fw" in text:
        for case in ("boot1_write_fails", "boot1_write_dropped"):
            out, trace = run(text, "bootcmd", case, tmp)
            assert not finished(out, trace), (where, case, out)
            assert "partconf 0" in trace[trace.index("partconf 2"):], (where, trace)
            assert not [line for line in trace if "0x10000 " in line or "0xf0000 " in line], (where, trace)


def check_restore(board, text, tmp):
    """The eMMC side's real bootcmd and altbootcmd with the reset button held or not."""
    where = f"{board} emmc"

    out, trace = run(text, "bootcmd", "ok", tmp, button=1)
    assert "*** restored - rebooting ***" in out and trace[-1] == "reset", (where, out, trace)
    assert "write part=1 0x0 0x400" in trace and "erase part=0 0x1d0000 0x10000" in trace, where
    assert len([line for line in user_area(trace) if line.startswith("write")]) == 6, (where, trace)

    cases = BOOT_AREA_CASES + ("switch_back_fails", "cfgstage_erase_fails", "no_cfgstage")
    if "en8811h-fw" in text:
        cases += ("boot1_write_fails", "boot1_write_dropped")
    for entry in ("bootcmd", "altbootcmd"):
        for case in cases:
            out, trace = run(text, entry, case, tmp, button=1)
            assert "*** GOLDEN RESTORE FAILED - halting ***" in out, (where, entry, case, out)
            assert "*** restored - rebooting ***" not in out, (where, entry, case, out)
            # Halted: no reset, no boot attempt, no environment write.
            assert not [line for line in trace if line in ("reset", "bootm", "saveenv")
                        or line.startswith("read part=0 ")], (where, entry, case, trace)
            if entry == "bootcmd":
                assert lit(trace) == RESTORE_FAILED[board], (where, case, lit(trace))
            if case in BOOT_AREA_CASES or case == "switch_back_fails":
                assert not user_area(trace), (where, entry, case, trace)

    # Without the button both commands still boot a slot.
    out, trace = run(text, "bootcmd", "ok", tmp)
    assert "GOLDEN RESTORE" not in out and trace[-1] == "reset", (where, out, trace)
    assert [line for line in trace if line.startswith("read part=0 ")], (where, trace)
    out, trace = run(text, "altbootcmd", "ok", tmp)
    assert "GOLDEN RESTORE" not in out and "saveenv" in trace and trace[-1] == "reset", (where, trace)
    assert [line for line in trace if line.startswith("read part=0 ")], (where, trace)


def check(board, medium, text, tmp):
    (check_install if medium == "snand" else check_restore)(board, text, tmp)


def rejects(board, medium, text, tmp):
    try:
        check(board, medium, text, tmp)
    except AssertionError:
        return True
    return False


def mutations(board, medium, text):
    """Regressions the fixture exists to catch, as (label, changed text)."""
    verify = (" && setexpr verifyaddr $fileaddr + 0x4000000 && mmc read $verifyaddr 0x0 0x400"
              " && cmp.b $fileaddr $verifyaddr 0x80000")
    yield "masked BL2 status", re.sub(
        r"^emmc_write_bl2=.*$", lambda m: "emmc_write_bl2=mmc partconf 0 1 1 1 && mmc erase 0x0 0x400 && "
        "mmc write $fileaddr 0x0 0x400" + verify + " ; mmc partconf 0 1 1 0", text, flags=re.M)
    yield "BL2 without read-back", text.replace(verify, "")
    yield "tolerated cfgstage failure", text.replace(
        ' ; then true ; else echo "*** cfgstage not erased ***" ; false ; fi',
        ' ; then else echo "*** cfgstage not erased ***" ; fi')
    if "en8811h-fw" in text:
        verify = (" && setexpr verifyaddr $fileaddr + 0x4000000 && mmc read $verifyaddr 0x0 0x120"
                  " && cmp.b $fileaddr $verifyaddr 0x24000")
        yield "PHY firmware without read-back", text.replace(verify, "")
        yield "masked PHY firmware status", text.replace(
            verify + " ; then mmc partconf 0 1 1 0 ; else mmc partconf 0 1 1 0 ; false ; fi",
            verify + " ; mmc partconf 0 1 1 0").replace(
            "=if mmc partconf 0 1 2 2", "=mmc partconf 0 1 2 2")
    if medium == "snand" and board in TEMPLATE_BOARDS:
        # The LEDs must follow the install's own status, the right way round.
        yield "status overwritten before the LEDs", text.replace(
            "run emmc_init ; if test $? = 0 ; then", "run emmc_init ; true ; if test $? = 0 ; then")
        yield "LED states swapped", text.replace(
            "run emmc_init ; if test $? = 0 ; then", "run emmc_init ; if test $? != 0 ; then")
    if medium == "emmc":
        yield "boot after a failed restore", text.replace(
            "then run golden_restore ; else run ab_seed ; run ab_setpart ; run boot_emmc ; "
            'echo "*** boot failed - rebooting ***" ; reset ; fi',
            "then run golden_restore ; fi ; run ab_seed ; run ab_setpart ; run boot_emmc ; "
            'echo "*** boot failed - rebooting ***" ; reset')
        yield "reset after a failed restore", text.replace(
            'echo "*** GOLDEN RESTORE FAILED - halting ***" ; fi',
            'echo "*** GOLDEN RESTORE FAILED - halting ***" ; fi ; reset')


with tempfile.TemporaryDirectory(prefix="emmc-install-") as tmp:
    tmp = Path(tmp)
    root = tmp / "tree"
    root.mkdir()
    count = 0
    for board, medium, text in environments(root):
        check(board, medium, text, tmp)
        for label, changed in mutations(board, medium, text):
            assert changed != text, (board, medium, label, "mutation did not apply")
            assert rejects(board, medium, changed, tmp), (board, medium, label, "not caught")
        count += 1
    assert count == 2 * (len(TEMPLATE_BOARDS) + len(HAND_BOARDS)), count

print(f"eMMC install and golden restore failure handling ({count} environments): PASS")
