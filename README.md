# Assignment 1: Numeric Data Inspector (x86-64 NASM)

Topic: assembly basics, data representation, NASM syntax.
Code: [`src/numeric_inspector.asm`](src/numeric_inspector.asm), done in SASM (NASM, x64).

## A. Project overview

The idea of the Numeric Data Inspector is to see how data of different sizes is stored in memory and how the CPU does arithmetic in registers. The program has no input and doesn't print anything, everything is checked in the SASM debugger. It declares a few variables of different sizes, loads them into registers, copies them to `.bss` and does some arithmetic with them.

In short:

- 7 variables (`db`, `dw`, `dd`, `dq`) and a constant `MULTIPLIER equ 3`
- loading into 64-bit registers with `MOVZX` and `MOV`
- copies into `.bss` (memory -> register -> memory)
- add, sub, mul, div and remainder for 125 and 8
- -37 + 8 = -29 as a signed example
- 125 * MULTIPLIER = 375
- every result goes to its own variable in `.bss`, so I can see it in the memory window

## B. Environment and program structure

SASM with NASM in x64 mode, Intel syntax. SASM links the program with GCC, that's why the code starts from `main` like in C. For debugging it uses GDB.

### Program sections

- `.data` - variables with a value (`byte_value` ... `signed_number`), they are stored in the executable
- `.bss` - space without a value (`copy_*` and `*_result`). The file only keeps the size and the loader fills it with zeros. I made all of them `resq 1` so any 64-bit register fits.
- `.text` - code

At the top there is `default rel`, so every `[variable]` is RIP-relative (address = current instruction + offset). In 64-bit code data is usually addressed like this. After it comes `MULTIPLIER equ 3`.

### Entry point

```nasm
section .text
global main

main:
    push rbp
    mov rbp, rsp                    ; required for SASM debugging
    ...
    pop rbp
    xor eax, eax                    ; return 0
    ret
```

The C runtime starts first and calls `main`, and `ret` goes back to it. `global main` is needed so the linker can see the label, without it you get undefined reference to `main`.

### Registers and memory

Variables are in RAM, registers are inside the CPU and much faster. x86 also doesn't allow two memory operands in one instruction, so the pattern is load -> calculate in registers -> store. More about this in question 7.

For the data I only used RAX, RCX, RDX and R8-R10, they can be changed without saving them first. RBP is saved with `push rbp` / `pop rbp`.

## C. Data representation

### Declared data and sizes

| Variable | Directive | Size | Hex | Decimal |
|---|---|---|---|---|
| `byte_value` | `db` | 1 | `0x2A` | 42 |
| `word_value` | `dw` | 2 | `0x1234` | 4660 |
| `dword_value` | `dd` | 4 | `0x12345678` | 305419896 |
| `qword_value` | `dq` | 8 | `0x1122334455667788` | 1234605616436508552 |
| `first_number` | `dq` | 8 | `0x7D` | 125 |
| `second_number` | `dq` | 8 | `0x08` | 8 |
| `signed_number` | `dq` | 8 | `0xFFFFFFFFFFFFFFDB` | -37 |
| `MULTIPLIER` | `equ` | - | - | 3 |

Size is in bytes. In total `.data` is 1 + 2 + 4 + 8 + 8 + 8 + 8 = 39 bytes and `.bss` is 13 * 8 = 104 bytes.

`db`/`dw`/`dd`/`dq` = define byte/word/doubleword/quadword (1, 2, 4, 8 bytes). The directive fixes the size, so instructions should use the same size with the variable, like `byte [byte_value]` or `word [word_value]`. For `.bss` it's `resb`/`resw`/`resd`/`resq`, and they take a count, not a value.

### Variables and constants

A variable like `first_number dq 125` has an address and can be changed while the program runs. `MULTIPLIER equ 3` doesn't exist in memory at all. NASM just puts `3` in its place when it assembles the code, so it has no address and you can't change it. That's why in my code `imul rax, r9, MULTIPLIER` is the same as writing `imul rax, r9, 3`.

### Binary and hexadecimal forms

| Value | Binary | Hex |
|---|---|---|
| 42 | `0010 1010` | `0x2A` |
| 4660 | `0001 0010 0011 0100` | `0x1234` |
| 305419896 | `0001 0010 0011 0100 0101 0110 0111 1000` | `0x12345678` |
| 125 | `0111 1101` | `0x7D` |
| 8 | `0000 1000` | `0x08` |
| -37 (low byte) | `1101 1011` | `0xDB` |
| -29 (low byte) | `1110 0011` | `0xE3` |

1 hex digit = 4 bits, so binary is easy to write in groups of 4 (`0x1234` -> `0001 0010 0011 0100`).

### Signed integers (two's complement)

-37: take +37, invert the bits, add 1.

```
 +37        = 0000 0000 ... 0010 0101   (0x...25)
 invert     = 1111 1111 ... 1101 1010   (0x...DA)
 add 1      = 1111 1111 ... 1101 1011   (0xFFFFFFFFFFFFFFDB)  = -37
```

Top bit is 1 so it's negative. The result -29 is `0xFFFFFFFFFFFFFFE3` (check: `0xE3` = 227 = 256 - 29).

### Little-endian layout of `qword_value`

The lowest byte goes to the lowest address, so `0x1122334455667788` is stored like this:

```
addr: +0 +1 +2 +3 +4 +5 +6 +7
byte: 88 77 66 55 44 33 22 11
```

The other variables are stored the same way, for example `word_value` is `34 12` and `dword_value` is `78 56 34 12` in memory.

## D. Implementation and results

### Data transfer instructions

```nasm
movzx rax, byte [byte_value]    ; 8 -> 64 bit, upper 56 bits = 0
movzx rcx, word [word_value]    ; 16 -> 64 bit, upper 48 bits = 0
mov   edx, [dword_value]        ; no movzx r64, r/m32, but a 32-bit write clears the upper half of rdx
mov   r8,  [qword_value]
mov   r9,  [first_number]       ; 125
mov   r10, [second_number]      ; 8
```

Then every register is stored into its `copy_*` variable. `mov [a], [b]` is not allowed, so a copy always goes through a register.

### Register operands and memory operands

`mov [copy_first], r9`: `[copy_first]` is a memory operand (address is calculated, then RAM is accessed), `r9` is a register operand. In the arithmetic the addition takes 8 from memory (`add rax, [second_number]`) and the subtraction from a register (`sub rax, r10`). Result is the same.

### Arithmetic instructions

Add, sub, mul and div start with `mov rax, r9`, and the result stays in RAX before it's stored. `add`, `sub` and two-operand `imul rax, r10` are simple. The parts worth noting:

- Division: `DIV r64` divides the 128-bit RDX:RAX, so RDX must be cleared first with `xor edx, edx`. Otherwise whatever was in RDX becomes the upper half of the dividend. After `div r10`, RAX = quotient (15) and RDX = remainder (5).
- Signed: `mov rax, [signed_number]` and `add rax, r10`. `ADD` is the same instruction for signed and unsigned, two's complement handles it, so -37 + 8 = -29 just works. SF is 1 after it because the result is negative.
- Constant: `imul rax, r9, MULTIPLIER`, three-operand `IMUL` with an immediate, RAX = R9 * 3.

### Results

Checked at a breakpoint on `pop rbp`. All values matched what I expected:

| Variable | Operation | Expected | Actual (SASM) |
|---|---|---|---|
| `copy_byte` | copy of `byte_value` | `0x2A` | `0x2A` |
| `copy_word` | copy of `word_value` | `0x1234` | `0x1234` |
| `copy_dword` | copy of `dword_value` | `0x12345678` | `0x12345678` |
| `copy_qword` | copy of `qword_value` | `0x1122334455667788` | `0x1122334455667788` |
| `copy_first` | copy of `first_number` | 125 | 125 |
| `copy_second` | copy of `second_number` | 8 | 8 |
| `sum_result` | 125 + 8 | 133 | 133 |
| `diff_result` | 125 - 8 | 117 | 117 |
| `product_result` | 125 * 8 | 1000 | 1000 |
| `quotient_result` | 125 / 8 | 15 | 15 |
| `remainder_result` | 125 mod 8 | 5 | 5 |
| `signed_result` | -37 + 8 | -29 (`0xFFFFFFFFFFFFFFE3`) | -29 (`0xFFFFFFFFFFFFFFE3`) |
| `scaled_result` | 125 * `MULTIPLIER` | 375 | 375 |

Registers after the loads (breakpoint on `mov [copy_byte], rax`):

```
RAX = 0x000000000000002A   (42)
RCX = 0x0000000000001234   (4660)
RDX = 0x0000000012345678   (305419896)
R8  = 0x1122334455667788
R9  = 0x000000000000007D   (125)
R10 = 0x0000000000000008   (8)
```

### Screenshots (SASM)

Registers after loading:

![Registers after loads](docs/screenshots/01_registers_after_load.png)

Copies in `.bss`:

![Copies in memory](docs/screenshots/02_memory_copies.png)

After `div`, quotient in RAX and remainder in RDX:

![Division registers](docs/screenshots/03_division_registers.png)

All results:

![Arithmetic results](docs/screenshots/04_arithmetic_results.png)

-29 in hex and 375:

![Signed result](docs/screenshots/05_signed_result.png)

## E. Instructions to assemble and run

1. Open SASM, in Settings > Build set Mode = x64 and Assembler = NASM (rest default).
2. File > Open -> `src/numeric_inspector.asm`.
3. Build > Build this, then Build > Run (F9). Nothing is printed and the exit code is 0, that's expected.
4. To see the values put a breakpoint (click on the line number, e.g. on `pop rbp`) and start Debug (F5). Then open Show Registers and Show Memory from the Debug menu. In the memory window you can add variables by name (`sum_result`, `signed_result`, ...) and choose the type (I used Smart and Hex) and size (`q` = 8 bytes). F10 is step over, F11 is step into.

## F. Reflection

In C division is one line, `c = a / b;`. Here I had to load both numbers, remember that `DIV` uses RDX:RAX, clear RDX myself and then get the quotient and remainder from two different registers. That's how the whole program works: the data is in memory, the results are calculated in registers, and every instruction either moves a value between them or changes a register. In C the compiler does all of this for me and also checks types, in assembly nothing checks types. I also didn't really get before that memory doesn't know what a value means. `0xFFFFFFFFFFFFFFDB` is -37 or a huge positive number, depending on the instruction (`IDIV` or `DIV`, `MOVSX` or `MOVZX`). And little-endian was much clearer after I saw `88 77 66 55 44 33 22 11` for `qword_value` in memory than from the definition in the lecture.

The most annoying part was operand sizes. NASM wants `byte` or `word` when it can't tell the size, and there's no `MOVZX` from 32 bits, so for `dword_value` I used `mov edx, [dword_value]` which zero-extends anyway. 64-bit addressing was confusing too, that's why `default rel` is there. Since the program prints nothing I had to check everything in the debugger, so now I'm used to reading registers and memory directly.

## Data representation analysis (questions 1-10)

### 1. Binary, decimal and hexadecimal

The same number in different bases. Decimal (base 10) is what we normally use, binary (base 2) is how the hardware stores everything, and hex (base 16, digits 0-9 and A-F) is a short form of binary: 1 hex digit = 4 bits, 1 byte = 2 hex digits. That's why debuggers show memory in hex.

### 2. 42 in binary and hexadecimal

42 -> 21 r0 -> 10 r1 -> 5 r0 -> 2 r1 -> 1 r0 -> 0 r1, remainders from the bottom: 101010, as a byte `0010 1010`.
Hex: 42 = 2 * 16 + 10 = `0x2A` (10 = A). It's `byte_value` in my program.

### 3. Bits per data size

8, 16, 32 and 64 (byte, word, doubleword, quadword).

### 4. Signed and unsigned integers

Unsigned: all bits are the value, n bits = 0 to 2^n - 1 (byte 0-255). Signed: the top bit has a negative weight, n bits = -2^(n-1) to 2^(n-1) - 1 (byte -128 to 127). The bits in memory are the same, the instruction decides how to read them. For example `DIV` and `MOVZX` treat the value as unsigned, `IDIV` and `MOVSX` as signed.

### 5. Two's complement for negative numbers

Invert the bits of the positive number and add 1. For -37: `0010 0101` -> `1101 1010` -> `1101 1011` = `0xDB`, in 64 bits `0xFFFFFFFFFFFFFFDB` (full example in section C). The top bit is the sign. The main advantage is that signed numbers are added with the same circuits as unsigned, so plain `ADD` gives -37 + 8 = -29.

### 6. Why x86-64 is little-endian

Mostly compatibility, Intel kept this order from its older processors. It's also convenient: the low part of a value is always at the same address, so `mov al, [qword_value]` reads the low byte `0x88` without changing the address.

For `qword_value = 0x1122334455667788` the bytes in memory, starting from the lowest address, are `88 77 66 55 44 33 22 11`. So the lowest byte `0x88` comes first and the highest byte `0x11` is last (more in section C).

### 7. CPU register and memory location

A register is inside the CPU, has a name (RAX, R9, ...) and is 64 bits. There are only 16 general-purpose ones but they are almost instant. A memory location is a byte in RAM with an address, there are billions of them but it's much slower. Most instructions allow only one memory operand, so values go to registers for calculations and then back to memory.

### 8. What MOVZX does when loading into a 64-bit register

Copies the 8 or 16-bit value into the low bits and fills everything above with 0. After `movzx rax, byte [byte_value]` RAX is `0x000000000000002A`, no matter what was there before. This is for unsigned values. For signed there's `MOVSX`, it fills the upper bits with the sign bit, so byte `0xDB` gives 219 with `MOVZX` and -37 with `MOVSX`.

### 9. MOV and MOVZX

`MOV` needs the same size on both sides (`mov r8, [qword_value]`). `mov rax, byte [byte_value]` won't assemble, and `mov al, [byte_value]` only changes the low 8 bits, the other 56 keep old data. `MOVZX` is for a smaller source into a bigger register (see 8). Exception: `MOV` into a 32-bit register like `mov edx, [dword_value]` clears the upper 32 bits by itself, that's why there is no `MOVZX` for 32-bit sources.

### 10. Instruction pointer and general-purpose registers

RIP holds the address of the next instruction. The CPU fetches the instruction at RIP, decodes and executes it, then RIP moves forward by the instruction length, unless a jump, `call` or `ret` changes it. In SASM the highlighted line during debugging is the instruction at RIP.

General-purpose registers (RAX, RBX, RCX, RDX, RSI, RDI, RBP, RSP, R8-R15) hold the data instructions work with: operands, intermediate results, addresses. Some have fixed jobs, e.g. RSP is the stack pointer and `DIV` always uses RAX and RDX.
