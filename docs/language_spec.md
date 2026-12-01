# Ruscal language specification

Which Turbo Pascal constructs Ruscal supports, and how closely. For a quick
answer to "will my program work?", the README's
[What's supported](../README.md#whats-supported) is the summary; this page
has the details, by topic: the language, then the standard units, then
what isn't supported yet, or never will be, and why.

- [Turbo Pascal, not ISO Pascal](#turbo-pascal-not-iso-pascal)
- The language: [programs and units](#programs-and-units), [types](#types),
  [expressions](#expressions), [statements](#statements),
  [routines and parameters](#routines-and-parameters),
  [objects](#objects), [pointers and memory](#pointers-and-memory),
  [strings](#strings), [input, output and files](#input-output-and-files),
  [other System routines and variables](#other-system-routines-and-variables),
  [compiler directives](#compiler-directives)
- The standard units: [Crt](#crt), [Printer](#printer),
  [Overlay](#overlay), [Dos](#dos), [WinDos](#windos), [Graph](#graph),
  [Ruscal's own units](#ruscals-own-units)
- [Not supported yet](#not-supported-yet), [never supported](#never-supported),
  [references](#references)

## Turbo Pascal, not ISO Pascal

Ruscal translates **Turbo Pascal** (Borland's dialect): it reads Turbo
Pascal 7.0 syntax and covers most of Turbo Pascal 5.5 to 7.0.
ISO 7185 "Standard Pascal" is not a target.

Why:

- Every program in `examples/` is Turbo Pascal: `uses Crt`, `string[30]`,
  units, `object` types, `file of Rec`, `Inc`/`Dec`, `ReadKey`, `GotoXY`.
  ISO Pascal has no units, no strings of that kind, no objects, and a
  different file model; an ISO translator could not run a single example.
- Turbo Pascal is a strict superset of what matters in ISO 7185 for ordinary
  programs, so ISO-style code mostly works anyway. The ISO features TP lacks
  (conformant arrays, `pack`/`unpack`, `get`/`put` buffer variables, some
  `goto` forms) are rare in real code.
- TP 7.0 is the final and best-documented version. Its Language Guide is a
  complete, freely available specification (see `notes/p2c.md` §4). The
  examples predate TP 7 (they are 5.5-era), so we treat 5.5's feature set as
  the must-have and 7.0's additions as nice-to-have.
- Free Pascal's `-Mtp` mode is an open-source reimplementation of this exact
  dialect and gives us a reference compiler for test outputs.

Semantics follow TP 7.0 defaults unless noted: `{$B-}` short-circuit boolean
evaluation, `{$R-}` no range checks on subranges (we always check array
indexes anyway), `{$I+}` I/O errors abort, `{$N-}` software reals (`Real` is
mapped to `f64`), 16-bit `Integer`.

What "supported" means: Ruscal accepts it, produces Rust that compiles and
behaves like TP, and there is a test for it.

## The language

### Programs and units

- `program Name;` (parameters after the name are ignored, as in TP), and
  the main block `begin ... end.`
- `const`, `type`, `var` and `label` sections, repeated and in any order
- `procedure` / `function` declarations, nested to any depth, recursive;
  `forward` declarations
- `unit` with `interface` / `implementation` / initialization block; `uses`
  in programs and in both unit sections; name resolution across units
- Whole-program compilation from a program file that pulls in its units
- `external` routines written in Rust: `{$L sound.rs}` names the Rust
  file, as TP's `{$L sound.obj}` named an object file; see
  [Calling Rust](calling_rust.md). An `.OBJ` file can't be linked
- Comments `{ }` and `(* *)`, including the examples' `{t ... }` headers
- Shadowing of built-in names by user declarations (`procedure Exit(var
  leave: boolean)` and `type ShortString = string[20]` both appear in the
  examples)

### Types

Numbers, characters and enumerations

- `Integer`, `LongInt`, `ShortInt`, `Word`, `Byte`, `Real`, `Boolean`, `Char`
- `{$N+}` types (TP 7 with the 8087): `Single` is an `f32`, `Double` and
  `Extended` are `f64`s; `SizeOf` and typed files give them TP's 4, 8
  and 10 bytes (an `Extended` in the 8087's 10-byte format), so files
  TP wrote read back. Arithmetic is done in `f64`, a `Single`'s too, as
  the 8087 worked in extended precision and rounded when it stored a
  `Single` (`s = (f64::from(s) + 1.0) as f32`). An `Extended` has an
  `f64`'s precision, not the 8087's 64 bits, so its last digit can
  differ. `Comp` isn't supported (see [Never supported](#never-supported)). Ruscal is more lenient than TP 7 in
  two ways: it takes these types without `{$N+}` (TP said "Must be in
  8087 mode to compile this", so there's no TP output to compare), and a
  `Double` or `Extended` for a `var Real` parameter (TP wants the same
  type; a `Single` is refused, as an `f32`). `Write` and `Read` on a
  typed file take a variable of exactly the file's type, as in TP
  (`Write(F, Word(I))`, of the same size, counts as one for a `file of
  Word`; `Read(F, Word(I))` doesn't, as no typecast is a place to write
  to here, though TP took it); Ruscal also
  takes a `const` parameter there, which TP refused. A constant too big
  for a `Single` (`S := 1E39`) is an error: TP stored an infinity, and
  Rust refuses the `f32` literal.
  Under `{$N+}`, `Write` prints every
  real type as TP 7 did with the 8087, with 15 digits and a 4-digit
  exponent (` 1.00000000000000E-0001`, against ` 1.0000000000E-01`
  without it), and `Round` at run time rounds half to even, as the 8087
  does (`Round(2.5)` is 2), where TP's default (`{$N-}`) and a constant
  round half away from zero (3). (Ruscal's `Real` is an `f64`, so under
  `{$N+}` it prints `0.1` as `1.00000000000000E-0001`, where TP's
  6-byte `Real` showed `1.00000000000023E-0001`.) As in TP 7, the
  print format is each file's own: a unit compiled with a different
  setting from the program's prints its reals its way (and a library,
  `--lib`, with no program, prints a `{$N+}` unit's reals the 8087's way).
- Enumerated types `(Red, Green, Blue)`; subranges `1..10`, `'A'..'Z'`,
  `Red..Blue`, an integer subrange stored in the smallest type that holds
  its bounds, as in TP (`1..12` is a byte, in `SizeOf` and in files).
  Likewise a subrange of an enum of more than 256 values whose upper
  bound fits a byte (`V10..V20`) takes 1 byte, where the enum takes 2.
  `Succ`, `Pred`, `Inc` and `Dec` past the ends of an enum (or of
  `Boolean`) are runtime error 201, as if `{$R+}` were on: TP with `{$R-}`
  stored the ordinal anyway, but a Rust enum can't hold a value outside it
- Named types and type aliases

Arrays and records

- `array[lo..hi] of T`, multi-dimensional `array[a..b, c..d]`, nested arrays,
  any ordinal index type (integer, char, enum, subrange); `packed` accepted and
  ignored. Char-indexed and enum-indexed arrays; `for` over chars and enums
- `record ... end`, nested records
- Anonymous record types in `var` declarations (`EndPoint: record x, y:
  integer; end`) and in record fields. One (or an anonymous enum) becomes
  a Rust type named after its variable or field, `AnonymousEndPoint`, so
  it isn't taken for a type the program named.
- Variant records with a tag field (`case Kind: Shape of Circle: (R:
  Integer); Rect: (W, H: Integer)`): every variant's fields can be set and
  read, through `with` and as `var` arguments; labels are checked like
  `case` labels; a typed constant gives the tag and the fields of the variant it selects.
  `SizeOf` and `file of` use TP's layout, where the variants share the
  bytes after the fixed fields: a file stores the variant the tag selects.
  Reading another variant's field gives its own last value, not the bytes
  of the variant in use (TP overlaid them)
- Variant records without a tag field (`case Integer of 0: (L: LongInt);
  1: (Lo, Hi: Word)`): the variants share TP's bytes, so writing one and
  reading another works as in TP (type punning), in place (`Inc(p.Hi)`,
  `p.B[4] := 0`), as `var` arguments (but not two of one record in one
  call), in files, `Move`, untyped parameters and typed constants. A
  tagless part holding a pointer or a file keeps its variants separately
  and can't be stored as bytes
- A variant part nested at the end of a variant, and records inside a
  variant: in a tagged part, flattened, and a file keeps the variants each
  tag selects; in a tagless part, all of it TP's bytes

Sets and typed constants

- Sets: `set of T` (`T` with ordinals 0 to 255: `Char`, `Byte`, `Boolean`,
  an enumeration, a subrange like `0..9`), literals with ranges
  (`['a'..'z', '_']`), `in`, `+ - *`, `= <> <= >=`, `Include`/`Exclude`,
  set constants and typed constants, sets in records (also in `file of`
  records, as 32 bytes) and parameters. A value outside the element range
  is never in a set (`300 in s` is False for a `set of Byte`, for a
  constant or a variable; Free Pascal cuts a variable down to a byte)
- Typed constants (`const Days: array[0..6] of String[9] = (...)`;
  `const x: integer = 5`), which are initialized variables in TP; of
  records, and (TP 7) of objects, inherited fields too (`const K: TKid =
  (Count: 5; Step: 2)`, as `TKid { base: TBase { count: 5 }, step: 2 }`).
  An object with virtual methods works without a constructor call, as TP
  set up its VMT itself. TP wants the fields in their declared order, from
  the first; Ruscal also takes them in any order

Strings, pointers, objects and procedural types have sections of their
own below.

### Expressions

- Integer and real arithmetic with TP's promotion rules; `/` is always real;
  `div`, `mod`; unary minus. Dividing by zero, with `/` as with `div` and
  `mod`, stops with runtime error 200, as in TP; so do `div` and `mod` of
  the most negative Integer by -1, as TP's divide trap gave. As in TP,
  `div` or `mod` by a constant 0, and a constant `/` by 0 (`1.0 / 0.0`,
  `1 / Z`), are errors when Ruscal compiles; `x / 0` of a variable stops
  at run time
- `and`, `or`, `not`, `xor` on booleans (short-circuit) and on integers;
  `shl`, `shr` (TP's: `shr` is a logical shift, and shifting by the type's
  width or more gives 0)
- Comparisons on numbers, chars, strings, booleans, enums
- String concatenation `+`, char/string mixing
- Integer, real (`1.5`, `1E3`), char (`'a'`, `#13`, `^M`), string (`'it''s'`),
  boolean literals; `nil`. A hex integer (`$FF`) is a 32-bit pattern, as
  in TP: up to `$FFFFFFFF`, and past `$7FFFFFFF` it's a negative LongInt
  (`$FFFFFFFF` is -1).
- Typecasts between ordinal types `Integer(c)`, `Char(65)`, `Ord`, `Chr`.
  A typecast as a place (`Word(I) := 5`, `Val(S, Word(I), N)`), which
  treats a variable's bytes as another type, is refused (TP allows it for
  the same size); only an untyped parameter can be seen that way
- Constant expressions in `const` sections, array bounds and `case` labels,
  worked out in 32 bits as in TP (`C + 1` with `C = 32767` is 32768;
  one that doesn't fit, `MaxLongInt + 1` or `-$80000000`, is an error, as
  is a real one too big for a Real, `1E300 * 1E300`; so is a constant
  out of range for where it goes, `B := 300` for a Byte, in an
  assignment, a value argument (also `Crt`'s Byte and Word ones,
  `GotoXY(300, 1)`, and a single value for an open array) or a typed
  constant, as TP's "Constant out of range"; not yet for a subrange,
  which Ruscal checks against its host type), and
  kept in the Rust with their constants' names (`const M = K * 2 + 1` is
  `const M: i16 = K * 2 + 1;`), with TP 7's constant functions: `Abs`, `Chr`, `Hi`, `High`, `Length`,
  `Lo`, `Low`, `Odd`, `Ord`, `Pred`, `Round`, `SizeOf`, `Succ`, `Swap`,
  `Trunc`. A constant that is an enum value (`const Last = Sun`) has the
  enum's type, and `Succ`/`Pred` of one must stay in the enum. A call
  with constant arguments (`Hi(-1)`) is written as its value. Typecasts
  of constants to an integer type, `Char`, `Boolean` or an enum are
  constant too (`const W = Word(-1)` is the Word 65535, `case b of
  Byte(300):` is 44); elsewhere a typecast of a number is written as its
  value (`Word(-1)` is `65535_u16`)
- Function calls, including calling a function name as the result variable
  inside its own body
- Operator precedence exactly as TP (`not` > `* / div mod and shl shr` > `+ -
  or xor` > relational)

### Statements

- Assignment; compound `begin ... end`; `if`/`then`/`else` (dangling else
  binds to the nearest `if`)
- `while`, `repeat ... until`, `for ... to/downto` (ordinal loop variables of
  any ordinal type), `case ... of` with lists and ranges (of numbers,
  chars, enums and Booleans) and `else`. As in TP, a label may repeat or
  overlap an earlier one, and the first wins; a label the value can never
  equal (300 for a `Byte`, a range like `5..1`) is an error. The selector
  may be a constant (`case 2 of`, `case 'a' of`)
- `Break`, `Continue` (TP 7; `Continue` in `repeat` still runs the `until`
  test)
- Procedure calls; `Exit`; `Halt` / `Halt(n)`
- `with` statements (single and multiple record expressions, records and
  objects, through pointers). A body may not change an array index that
  chooses the record (`with a[i] do ... i := 2` is an error), and a field
  can't be a `for` loop's variable
- `label` and `goto` (names or numbers, `10:`): some uses, not all.
  Ruscal supports the ones Rust can say directly, with a labeled block
  or loop: a jump forward, to a label later in the same statement list
  or one around it (out of nested loops, past the rest of a routine), and
  a jump back, to a label earlier in such a list. Rust has no `goto`: it
  keeps control flow structured so that it can check every variable is
  set before it's read and every borrow is still valid, so jumping into
  the middle of a loop has no direct translation. (It could be emulated,
  with a loop around a `match` on a "where to go next" variable, but the
  code would no longer read like the Pascal.) Refused, with a link to
  a rewrite: a jump into a statement the `goto` isn't in, and two jumps
  whose blocks would cross. `Break` and `Continue` inside the statements
  a `goto` skips or repeats work too (the loop gets a Rust label).
  Statements that can never run (after a `goto` or `Exit`, before the
  next label) are kept in the Rust, commented out

### Routines and parameters

- Value, `var` and `const` parameters (TP 7); passing arrays, records and strings both ways.
  A `const` parameter can't be changed (assigned, passed by `var`, read
  into, changed through `with`), as in TP; a method may be called on one,
  and `p^ := x` writes through one. As in TP 7, a `const` string, or a
  record, array or object that isn't exactly 1, 2 or 4 bytes, is passed
  by reference (`&PString` in Rust; `PString` is the runtime's Pascal
  string): a method called on one changes the
  caller's object, and a routine that changes the global it was given
  sees the change through the parameter. A scalar, a set and a small
  record are copied. (One exception: an argument through a pointer,
  `Show(P^)`, that the routine writes through is copied, so the change
  doesn't show; see `docs/architecture.md` §15.)
- A parameter's or result's type is a type's name, as in TP: `p: ^Node`
  is an error that says to declare `PNode = ^Node` and use that
- Different fields of one record may be passed as two `var` arguments
  (`Init(p.x, p.y)`, also through a pointer: `q^.x, q^.y`,
  `arr[i]^.x, arr[i]^.y`, `q^.a[1], q^.y`); the same place
  twice, a record and its field, a pointer and a field behind it
  (`F(q, q^.x)`), or two elements of one array may not
- Open array parameters (TP 7), which take an array of any size:
  `a: array of T`, `var` or `const` too. The
  argument is an array of `T` of any size and bounds, one `T`, another
  open array, or (`array of Char`) a string constant. Inside, `a[0]` to
  `a[High(a)]`; `Low(a)` is 0 and `SizeOf(a)` the elements' bytes. A value
  one is a copy, as in TP. Not allowed, as in TP: assigning one as a
  whole, passing one where a fixed-size array is wanted, a `string`
  variable for `array of Char`, `array of T` anywhere but a parameter
- Untyped `var` parameters (`procedure Dump(var Data; Size: Word)`): the
  routine sees the caller's variable as TP's bytes, through a typecast
  (`TBytes(Data)[i]`, read or written; `TRec(Data)` read, or assigned as a
  whole, or `with TRec(Data) do`; `High`, `Low` and `SizeOf` of one,
  `High(TWords(Data))`), and can pass it on. An argument can start inside a variable
  (`Dump(s[1], 3)`, `Dump(buf[10], 5)`). The bytes are copied in and
  written back when the routine returns; nothing else can see the
  variable in between, so a program can't tell
- A file parameter must be `var`, as in TP ("Files must be var
  parameters"), in a routine, a method or a procedural type
- Function results of an ordinal type, a real, a string or a pointer, as
  in TP 7; a record, array, set, object or file is an error there ("Invalid
  function result type"), and so it is here
- Procedural types (`type Func = function(X: Real): Real`; anonymous in a
  `var`, too), whose values are routines, like Rust's function pointers:
  variables, parameters, record fields, array elements and typed
  constants of them; a routine of the program as a value (`F :=
  Square`, `Plot(Square)`); calls through them (`F(x)`, `R.F(x)`,
  `Ops[i](x)`, `H.S;`, `Arr[1];`, `PS^;`, with `var` parameters too); a parameterless function value
  (in a variable, field or element) called in an expression (`N := F`,
  `N := R.Next`) and copied where a procedural value is wanted (`G := F`,
  `Run(F)`); `nil`, `Assigned(F)`, `@F` as a
  `Pointer`, and `@F = @Square`, `@F = nil`. A routine that uses globals
  works too: every routine of the type takes the globals any of them
  uses, even a global of the type itself (a state machine whose states
  set `Current`, or recursion through a global `Fact`). Refused, with TP's reasons: a nested routine, a method or a
  standard routine as a value, a function returning a procedural type,
  and `F = G` (which calls them in TP; write `@F = @G`). `{$F+}` and `far`
  aren't required. A procedural value is 4 bytes (`SizeOf`), stored in a
  file or seen as bytes as 4 zeros, and reads back as nil. Calling a nil
  one is runtime error 216, as in protected-mode TP 7.

### Objects

TP 5.5's object-oriented programming.

- `object` types with fields and methods, implicit `Self` field access,
  method implementations `procedure T.M(...)`, nested procedures inside
  methods that use `Self` fields
- Single inheritance `object(Parent)`, inherited field and method access,
  passing a descendant where an ancestor is expected (by `var`, or by value
  and in assignments, which copy the ancestor part: unlike TP, the copy
  then acts as the ancestor, since TP also copied the virtual method table)
- `private` keyword accepted and ignored
- `virtual` methods: dispatch through `Self`, through `var` parameters of an
  ancestor type, and through pointers (a pointer to an object may point to a
  descendant); `constructor`/`destructor` (`New(p, Init)` must name a
  constructor and `Dispose(p, Done)` a destructor), `inherited Method`,
  `Ancestor.Method(...)`, `New(p, Init(...))`, `New(PType, Init(...))` as a
  function, `Dispose(p, Done)`, `TypeOf` (compared with `=`/`<>`). Not yet:
  a descendant hiding a static method that calls virtual ones; a procedure
  nested in a method that calls a virtual method of the method's object,
  or passes its `Self` to a `var` parameter of a type with virtual methods
  (both errors)

### Pointers and memory

- `^T` types, `New`, `Dispose`, `nil`, `p^`, `p^.field`, pointer equality,
  pointers inside records (linked lists, trees; a field's type may be
  written in place, `Next: ^Node`, and becomes `Ptr<Node>`), `var` parameters of pointer
  type, passing `p^` and `p^.field` as `var` arguments
- The untyped `Pointer`: it holds any typed pointer (`p := node`), is cast
  back with `PNode(p)^.x` (a cast to the wrong type is runtime error 204),
  gets a new record from `New(PNode(p))` (and frees it with
  `Dispose(PNode(p))`),
  compares with typed pointers and `nil`, and gets raw memory from
  `GetMem(p, Size)`, which `p^` passes as untyped memory (`BlockRead(f,
  p^, n)`, `Move(p^, x, n)`). `GetMem` for a typed pointer allocates the
  whole type, which covers the dynamic-array idiom (`GetMem(a, n *
  SizeOf(Integer))` with `a: ^array[0..999] of Integer`). `FreeMem(p,
  Size)` frees either. A type cast of the memory itself, `TRec(p^).A`, is
  an error that asks for a typed pointer instead, `PRec(p)^.A`
- `FillChar` and `Move` on any variables, as TP's bytes: between
  different types, part of a record or array, with any value. A count past
  the end of a variable is runtime error 201 (TP overwrote whatever came
  next), and an error at compile time when it's a constant
- `SizeOf` (TP's sizes: `Real` is 6 bytes, `string[n]` n+1, records
  unpadded, objects with TP's 2-byte VMT field (a pointer to the type's
  table of virtual methods) when they have a
  constructor, destructor or virtual method; in the Rust, `SizeOf(Rec)`
  is `Rec::SERIALIZED_SIZE`, a constant built from the fields' sizes, and
  `SizeOf` of a `string[n]` is `serialized_string_size(n)`); `High`/`Low`
  (arrays, strings, ordinal types); all three are constants
- Faked, so old programs run: `MemAvail`/`MaxAvail` (512,000 bytes),
  `Mark`/`Release` (records are freed when nothing points to them, so they
  do nothing)

### Strings

- `String`, `String[n]`; indexing `s[i]`, `s[0]`
- `Length`, `Copy`, `Pos`, `Delete`, `Insert`, `Concat`, `UpCase`, `Str`,
  `Val` (as Free Pascal: a number too big for the variable wraps with code
  0, a minus sign is an error for a Byte or Word, and after an error the
  variable is 0)
- Packed strings, `array[M..N] of Char`: a string constant can be assigned
  to one (exactly N characters, as TP's Language Guide says; a zero-based
  array also takes a shorter one, padded with `#0`, as Free Pascal does),
  also as a typed constant; and one can be used as a string: assigned to a
  string, compared, joined with `+`, passed as a string parameter (a
  zero-based one up to its `#0`, any other whole)
- `PChar` and the `Strings` unit (TP 7's extended syntax, `{$X+}`, on as in
  TP 7): string literals and zero-based `array[0..N] of Char` where a
  `PChar` is wanted; `P^`, `P[i]` (read and written); `P + I`, `I + P`,
  `P - I`, `P - Q` (a `Word`), `Inc(P)`/`Dec(P, N)`; `=`/`<>`/`<`/`>` and
  `nil`; `(P + I)^` and `(P + I)[J]`, read and assigned; `Write(P)`;
  `GetMem`/`FreeMem`, `Assigned`, and casts to and from
  `Pointer`. All 21 routines of `Strings`: `StrLen`, `StrEnd`, `StrMove`,
  `StrCopy`, `StrECopy`, `StrLCopy`, `StrPCopy`, `StrCat`, `StrLCat`,
  `StrComp`, `StrIComp`, `StrLComp`, `StrLIComp`, `StrScan`, `StrRScan`,
  `StrPos`, `StrUpper`, `StrLower`, `StrPas`, `StrNew`, `StrDispose`.
  Reading or writing past the end of a string's memory is runtime error
  201 (TP did no check). A `Char` array used as a `PChar` is lent a copy
  of its characters for the statement (see architecture.md), so a `PChar`
  into an array can't outlive the statement: `P := A`, `P := StrScan(A,
  '.')`, returning one, or passing the array to a routine that keeps its
  `PChar` parameter is an error at compile time (a routine that only
  reads or writes the characters, or keeps them in a local, is fine). The
  statement's other reads of the array (`Write(A)`, `A[i]`) see what it
  wrote through the `PChar`; a routine of the program it calls before the
  lend that may change the array runs first, as its own statement; one
  called after the lend is an error at compile time
- The standard routines take C-style strings too (TP 7, chapter 16):
  `Write` prints a zero-based `Char` array up to its `#0` (any other
  `Char` array whole), `Read` fills one with the rest of the line (cut to
  fit) and a `#0`, `Str` puts its digits in one, and `Val`, `Assign` and
  `Rename` take one or a `PChar`

### Input, output and files

- `Write`, `Writeln`, `Read`, `Readln` on the console, with `:width` and
  `:width:decimals` formatting, TP's default real format, `TRUE`/`FALSE`
- `Text` files: `Assign`, `Reset`, `Rewrite`, `Append`, `Close`, `Read`,
  `Readln`, `Write`, `Writeln`, `Eof`, `Eoln`, `SeekEof`, `SeekEoln`,
  `Erase`, `Rename`, `Flush`.
  `{$I-}` with `IOResult`: an I/O error (including a bad number in `Read`)
  sets `IOResult` instead of stopping the program, and further I/O is
  skipped until `IOResult` is read.
- `file of T`: `Assign`, `Reset`, `Rewrite`, `Close`, `Read`, `Write`,
  `Seek`, `FilePos`, `FileSize`, `Eof`, `Erase`, `Truncate`; records are
  stored in Turbo Pascal's own layout, the size `SizeOf` gives: a
  `string[n]` takes n+1 bytes, a `Real` TP's 6-byte format, a set of an
  enum or Boolean as few bytes as its values need, an object with a
  constructor, destructor or virtual method TP's 2-byte VMT field after
  the fields of the type that adds it (read past, written as zeros), so files written by TP
  programs (`examples/database/mark.dat`) can be read
- Untyped files (`file`): `Reset(f, RecSize)`/`Rewrite(f, RecSize)` (128
  bytes if not given), `BlockRead(f, Buf, Count [, Result])` and
  `BlockWrite` into and from any variable's bytes (also from inside one:
  `BlockWrite(f, s[1], Length(s))`), `Seek`/`FilePos`/`FileSize`/`Eof`/
  `Truncate` in records. Without `Result`, reading fewer than `Count`
  records is runtime error 100; with it, only the bytes read change. A
  `Count` whose records don't fit the buffer is runtime error 201 before
  anything is read, even if the file has less left (the user's call; TP
  would have overwritten what followed the buffer had the file been
  longer)
- File variables inside records and objects; `var` file parameters
- `Input` and `Output` as file arguments (`Writeln(Output, x)`), also
  passed to a `var f: Text` parameter (`Report(Output)`); they're always
  the console, so `Assign`/`Reset`/`Rewrite` on them is an error.
  `Assign(f, '')` is standard input and output, as in TP
- `Erase` of a read-only file fails with access denied (5), as in DOS
- `GetDir` (and `ChDir`, `MkDir`, `RmDir`). Drive C: is the file system's
  root (`/`) unless `RUSCAL_DRIVE_C` says otherwise, so `GetDir` and
  `FExpand` give the real path (`C:\USERS\JJ\GAMES`); other drives exist
  only when mapped (`RUSCAL_DRIVE_A`), and a name on an unmapped drive
  isn't found. File names with a drive letter go to that drive's
  directory (DOS path translation: `a:\tictac` → a configured directory);
  `A:X` is relative to the current directory when it's on drive A
  (Ruscal keeps one current directory, not one per drive), and `..` stops
  at the drive's root. `GetDir` and `FExpand` agree: after
  `ChDir('A:\SUB')`, `GetDir(1)` is `A:\SUB` and `FExpand('A:X')` is
  `A:\SUB\X`
- Faked: `SetTextBuf` (files are buffered already)

### Other System routines and variables

- `Ord`, `Chr`, `Succ`, `Pred`, `Inc`, `Dec`, `Odd`, `Abs`, `Sqr`, `Sqrt`,
  `Sin`, `Cos`, `ArcTan`, `Ln`, `Exp`, `Trunc`, `Round`, `Int`, `Frac`, `Pi`,
  `Random`, `Random(n)`, `Randomize` (the same sequence as TP; see
  [References](#references)), `MaxInt`, `MaxLongInt`
- `Hi`, `Lo`; `Swap` (TP 7 documents "X is an expression of type Integer
  or Word; result type same as parameter". As TP's compiler and Free
  Pascal do, a Byte swaps as a Word and a ShortInt as an Integer; a
  constant folds to the Word made of its low 16 bits swapped, so
  `Swap(255)` is 65280 and `Swap(-1)` 65535; a LongInt trades its 16-bit
  halves, as Free Pascal allows); `Assigned`, `RunError`
- `ParamCount`, `ParamStr`
- System variables (and the units' `TextAttr`, `DosError`, ...; these can be
  read and set with `:=`, but not passed as `var` arguments or to `Inc`):
  `ExitCode` (the exit code when the program ends),
  `RandSeed`, `FileMode` (how `Reset` opens typed files), and `Input` and
  `Output` (see [Input, output and files](#input-output-and-files))
- Faked, so old programs run: `Test8087` (3)

### Compiler directives

Few programs need these: of the user's programs in `examples/`, only
`menu.pas` has one (`{$M $4000, 0, 0}`, the memory sizes `Exec` needed,
which Ruscal ignores); Ruscal's own `calls_rust.pas` links its Rust with
`{$L calls_rust.rs}`.

- `{$I-}`/`{$I+}` switch I/O checking (see
  [Input, output and files](#input-output-and-files))
- `{$Q+}`/`{$Q-}` switch overflow checking: in `{$Q+}` code,
  integer `+`, `-`, `*`, negation, `Abs`, `Sqr`, `Succ` and `Pred` stop
  with runtime error 215 when the result doesn't fit its type
  (`i.checked_add(1).unwrap_or_else(overflow)`); elsewhere they wrap, as in
  TP's default `{$Q-}`. `Inc` and `Dec` are never checked: they wrap even
  under `{$Q+}`, as Turbo Pascal 7 does (checked in DOSBox: `Inc(i)` at
  32767 is -32768, while `i := i + 1` is error 215). A constant expression
  (`2 + 3`, `C * 2`) is never checked: TP works it out when it compiles.
  (Division by a constant 0 is a compile error; see
  [Expressions](#expressions).)
- `{$N+}`/`{$N-}`: see the `{$N+}` types under [Types](#types). They hold
  for the whole file, so, as in TP 7, they go before the `uses` clause and
  the declarations (elsewhere they're an error)
- `{$X+}`, TP 7's extended syntax, is always on, as in TP 7 (see `PChar`
  under [Strings](#strings))
- The others are parsed and ignored, with a warning for ones that change
  semantics (`{$B+}`, `{$R+}`); `{$M}` and the overlay ones (`{$O+}`,
  `{$O UnitName}`, `{$F+}`) are ignored silently; include files
  (`{$I name}`) are an error

## The standard units

### Crt

The whole examples set uses it.

- `ClrScr`, `ClrEol`, `GotoXY`, `WhereX`, `WhereY`, `TextColor`,
  `TextBackground`, `Window`, `WindMin`, `WindMax`, `HighVideo`,
  `LowVideo`, `NormVideo`, `TextMode`, `ReadKey`, `KeyPressed`,
  `Delay`, `Sound`, `NoSound`, `InsLine`, `DelLine`, `AssignCrt` (a `Text`
  file on the screen and keyboard), colour constants `Black..White`,
  `Blink`, mode constants (`BW80`, `CO80`, ...)
- Variables: `TextAttr` (read and assign; it holds both colours),
  `LastMode` (set by `TextMode`), `CheckBreak` (when False, Ctrl-C comes
  back from `ReadKey` as `#3` instead of ending the program); faked, so
  they're remembered but change nothing: `DirectVideo`, `CheckSnow`,
  `CheckEOF`
- A non-TTY "plain" mode so scripted tests can drive these programs

### Printer

- `Lst`, a text file always open on the printer: `Write(Lst, ...)`,
  `Writeln(Lst, ...)`, `Flush(Lst)`, and passed to a `var f: Text`
  parameter (`Report(Lst)`). Faked: it appends to `printer.txt`,
  another file, or a command such as `lp`, as `RUSCAL_PRINTER` says (see
  the README). Reading from `Lst`, or reopening it, is an error

### Overlay

Faked: a Rust program has all its code in memory.

- `OvrInit`, `OvrInitEMS` (both succeed; no `.OVR` file is needed),
  `OvrSetBuf`/`OvrGetBuf`, `OvrSetRetry`/`OvrGetRetry` (remembered),
  `OvrClearBuf` (does nothing); `OvrResult` (read and assign),
  `OvrFileMode`, `OvrLoadCount` and `OvrTrapCount` (always 0); the
  `ovrOk`...`ovrNoEMSMemory` constants. `{$O+}`, `{$O UnitName}` and
  `{$F+}` are ignored silently

### Dos

- `GetDate`, `GetTime`, `FExpand`, `FSearch`, `FSplit` (parts cut to
  `DirStr`/`NameStr`/`ExtStr`; a shorter string variable is an error, as
  TP wants those types), `PathStr`/`DirStr`/`NameStr`/`ExtStr`,
  `Exec`, `DosExitCode`, `DosError` (a variable), `GetEnv`, `EnvCount`,
  `EnvStr`; `ChDir`/`MkDir`/`RmDir`/`GetDir` are in System
- `FindFirst`/`FindNext` with `SearchRec` and the attribute constants
  (`Directory`, `AnyFile`, ...): DOS wildcards (`*.*` matches every name),
  directories only with `Directory`, dot-files count as `Hidden`, matches
  in name order, `DosError` 18 when there are no more and 3 for a missing
  directory. `?` also matches nothing at the end of a name (`DATA?.DAT`
  finds `DATA.DAT`), `.` and `..` are listed in every directory but a
  root (`\`, or a drive's `A:\` wherever it's mapped), a link to a directory counts as a directory, and `VolumeID` alone
  finds nothing (there's no volume label). A copy of a `SearchRec` goes on
  from the same place by itself. `SearchRec.Name` is a full string (TP's
  was `string[12]`), so long names fit. Nothing tells Ruscal when a
  program is done with a search, so it keeps up to 10,000 (of which up
  to 100 that have run out), forgetting those used longest ago
- `GetFTime`/`SetFTime` (the file's real modification time, packed as DOS
  did), `PackTime`/`UnpackTime` with `DateTime` (seconds kept to 2; as in
  TP, an out-of-range field spills into the next, within the date or
  the time), and
  `GetFAttr`/`SetFAttr` on a `Text` or typed file: `ReadOnly` and
  `Directory` are real; `Hidden` is a name starting with `.`; `Archive`,
  `SysFile` and a `Hidden` set by `SetFAttr` are remembered while the
  program runs (faked: modern file systems have nowhere to keep them).
  They follow the file through `Rename`, and writing to it sets `Archive`
  again, as in DOS. `SetFTime` on a file open for writing sticks after
  `Close`, as in DOS, and works on a read-only file (except on Windows,
  which wants write access); a time that doesn't exist locally (the hour skipped
  when clocks go forward, day 0) moves to the nearest one that does.
  `DosError` is 2 for a missing file and 3 for a missing directory.
  TP's untyped `var F` took any variable; Ruscal wants a file
- Faked: `DosVersion` (DOS 6.22), `DiskFree`/`DiskSize` (512 MB free of a
  1 GB disk on every drive there is: real disks are too big for a
  `LongInt`; -1 for a drive `RUSCAL_DRIVE_x` doesn't map, as TP's
  invalid drive),
  `SetDate`/`SetTime` (don't change the computer's clock),
  `GetCBreak`/`SetCBreak` and `GetVerify`/`SetVerify` (remembered),
  `SwapVectors` (does nothing)
- `GetIntVec`/`SetIntVec` (faked): the 256 vectors hold what a program
  puts in them, and start as stand-ins for DOS's handlers, so saving a
  vector and restoring it works. `interrupt` procedures compile as ordinary
  procedures and `@Handler` gives their address, but there are no
  interrupts, so a handler is never called: `SetIntVec(..., @Handler)`
  gives a warning saying so, and for the timer's vectors (`$08`, `$1C`)
  points to the main-loop replacement in docs/timer_interrupts.md
- Refused with a clear error, since they need real DOS: `Intr`, `MsDos`,
  `Keep` (`Registers` is declared, with its `Word` registers, so a program
  using it gets that error; its `Byte` halves, `AH`, `AL` and so on, give
  the same reason)

### WinDos

TP 7's `Dos` unit with `PChar` strings.

- The routines without strings are `Dos`'s (`GetTime`, `GetFTime`,
  `GetFAttr`, `PackTime`, `DiskFree`, `GetIntVec`, ...). With strings:
  `FileExpand`, `FileSearch`, `FileSplit` (with its `fcXXXX` flags; a nil
  part isn't stored), `GetCurDir`, `SetCurDir`, `CreateDir`, `RemoveDir`
  (these four set `DosError`, 3 for a missing directory and 5 otherwise,
  rather than stopping with a runtime error), `GetArgCount`, `GetArgStr`,
  `GetEnvVar` (nil if the variable isn't set), and `FindFirst`/`FindNext`
  with `TSearchRec` (its `Name` an `array[0..255] of Char`, not TP's
  `[0..12]`, so a long modern file name isn't cut; only
  `SizeOf(TSearchRec)` shows it)
- `TDateTime` and `TRegisters` are `Dos`'s `DateTime` and `Registers`;
  the `faXXXX`, `fmXXXX`, `fsXXXX`, `fcXXXX` and flag constants and
  `DosError` are there. Not there: `TFileRec`/`TTextRec`

### Graph

Borland's BGI, as the examples use it.

- `InitGraph`/`Detect`/`CloseGraph`/`GraphResult`/`GraphErrorMsg`/
  `SetGraphMode`/`RestoreCrtMode`, `GetMaxX`/`GetMaxY`/`GetMaxColor`
- `SetColor`/`GetColor`/`SetBkColor`/`GetBkColor`, the 16 colour constants
  (`SetBkColor(c)` makes colour 0 a copy of colour `c` as the palette
  has it then, `SetBkColor(0)` brings back black, and a colour past 15
  changes nothing; `SetColor(17)` draws in colour 1, the low 4 bits, but
  `GetColor` says 17; all as TP 7 does)
- `PutPixel`/`GetPixel`, `Line`/`LineTo`/`LineRel`/`MoveTo`/`MoveRel`/
  `GetX`/`GetY`, `Rectangle`, `Bar`, `Bar3D`, `Circle`, `Arc`, `Ellipse`,
  `PieSlice`, `Sector`, `FillEllipse`, `FloodFill`, `GetArcCoords`
  (`ArcCoordsType`)
- `DrawPoly`/`FillPoly` with an array of `PointType` (TP's untyped `var
  PolyPoints` took any variable; Ruscal wants that array). `DrawPoly`
  doesn't close the shape; `FillPoly` fills it (even-odd rule) and
  outlines it closed. A `NumPoints` beyond the array's length uses the
  array's points (TP would read past it). Out-of-range `SetPalette`,
  `SetAllPalette` and `SetFillStyle` arguments change nothing, as the
  BGI's `grError` did
- `SetLineStyle`/`GetLineSettings` (`SolidLn`, `DottedLn`, ..., `NormWidth`,
  `ThickWidth`, `LineSettingsType`), `SetFillStyle`/`SetFillPattern`/
  `GetFillPattern`/`GetFillSettings` (`FillPatternType`,
  `FillSettingsType`), `SetWriteMode`
- `OutText`/`OutTextXY`, `SetTextJustify` (`LeftText`, `CenterText`,
  `RightText`, `TopText`, `BottomText`), `SetTextStyle` (default font only;
  scaled sizes), `GetTextSettings` (`TextSettingsType`),
  `TextWidth`/`TextHeight`
- `SetViewPort`/`ClearViewPort`/`ClearDevice`/`GetViewSettings`
  (`ViewPortType`), `GetAspectRatio`
- `SetPalette` (and the 16 EGA colour constants it takes, `EGABlack` ..
  `EGAWhite`), `GetPalette`/`GetDefaultPalette`/`SetAllPalette`
  (`PaletteType`; -1 leaves a colour), `GetPaletteSize`, `SetRGBPalette`
  (the VGA's 64 colour registers the EGA palette points into),
  `GraphDefaults`, `SetAspectRatio` (remembered; pixels stay square),
  `SetUserCharSize` (with `UserCharSize`), `GetDriverName` (`EGAVGA`),
  `GetModeName`/`GetMaxMode`/`GetModeRange`
- Faked: `InstallUserFont` gives a new font number (drawn in the built-in
  font), `SetGraphBufSize` does nothing. Refused: `RegisterBGIdriver`,
  `RegisterBGIfont` and `InstallUserDriver`, which link or load driver
  code; Ruscal's one driver is built in, so the calls can go
- `SetActivePage`/`SetVisualPage`: two pages in every mode (VGA had two
  only at 640x350), for flicker-free animation
- `GetImage`/`PutImage`/`ImageSize`, with `NormalPut`/`CopyPut`,
  `XORPut`, `OrPut`, `AndPut` and `NotPut`. The buffer (`p^` after
  `GetMem(p, ImageSize(...))`, or any variable) holds the image in TP's
  EGA/VGA layout: two `Word`s (width - 1, height - 1), then each row as
  bit planes 3 down to 0, 8 pixels a byte (`ImageSize` counts 2 bytes
  more, which `GetImage` leaves alone). So sprites saved by
  the original programs still draw. `ImageSize` of 64K or more is 0 with
  `GraphResult` `grError`. A buffer too small is runtime error 201.
  `PutImage` is clipped to the viewport (with `ClipOn`)

### Ruscal's own units

- `RscJson`, for reading and writing JSON (JSON strings up to 255
  characters); see [RscJson](rsc_json.md)
- `RscTurtle`, turtle graphics on top of `Graph`, with Graph3's turtle
  routines (`Forwd`, `TurnRight`, `PenUp`, `Wrap`, `TurtleWindow`, ...);
  see [RscTurtle](rsc_turtle.md)

## What isn't supported

### Not supported yet

Real TP features, not in the examples, worth doing in this order:

1. A variant part without a tag field nested inside one with a tag; a set
   in a variant part without a tag field
2. A `Pointer` cast back to a routine (`Func(P)`, `@F := P`)
3. A `goto` into a statement it isn't in, and jumps whose blocks would
   cross
4. Pointer arithmetic, `Addr`/`@` on variables (would need the
   place-descriptor representation from `architecture.md` §15)
5. `TextRec`/`FileRec`
6. A `PChar` kept into a `Char` array (`P := A`)
7. Vector (stroked) BGI fonts, `RegisterBGIfont`, custom drivers
8. `absolute` variables when both are scalars of the same size
9. The bundled-globals and place-descriptor options for pathological
   aliasing (see `architecture.md` §15)

Also not yet: `{$B+}` and `{$R+}` (see
[Compiler directives](#compiler-directives)), and the two object cases
under [Objects](#objects).

### Never supported

DOS and x86 machinery with no sensible Rust translation:

- `asm ... end`, `inline(...)`, `Intr`, `MsDos`, `Keep`, and calling an
  `interrupt` procedure as an interrupt (it compiles, and `SetIntVec`
  keeps it, but it never runs)
- `Mem`, `MemW`, `MemL`, `Port`, `PortW`, `Seg`, `Ofs`, `Ptr`, `CSeg`,
  `DSeg`, `SPtr`, `Addr` arithmetic, `absolute` at fixed addresses
- Real overlays (the [Overlay](#overlay) unit's routines are faked)
- `Exec` of real DOS executables (it runs the path through
  `std::process::Command`, so a DOS program like `turbo.exe` isn't found; `Exec('GAME.EXE')`
  runs `game`, a program built with `tpc`, if there's no `GAME.EXE`; as in
  DOS, a bare name runs from the current directory, never from `PATH`; a
  program using `Crt` hands the terminal over while the other one runs)
- Direct video memory writes (`DirectVideo` is accepted and ignored)
- `far`, `near`, `export`, Windows (`TPW`) units
- `Graph3` and `Turbo3`, the units TP 4.0 to 7.0 kept for Turbo Pascal
  3.0 programs (TP 3's turtle graphics, its `Kbd` file, and so on);
  `uses` of one says so
- `Comp`, the 8087's 64-bit integer: the error says to use `LongInt`
  if the values fit in 32 bits, or `Double` (exact for whole numbers up
  to 2^53)
- ISO-only: conformant arrays, `pack`/`unpack`, `get`/`put` with file buffer
  variables `f^`, `program(input, output)` header parameters (ignored)

## References

Where we checked how Turbo Pascal actually behaves. When the documentation
and Free Pascal disagree, TP wins; `tests/gen_expected.sh` uses `fpc -Mtp`
for expected output only where FPC matches TP (it doesn't for `shr` or
16-bit `for` loops, whose expected output is written by hand).

- Borland's [*Turbo Pascal Version 7.0 Language Guide*](https://turbopascal.org/wp-content/uploads/Turbo_Pascal_Version_7.0_Language_Guide_1992.pdf)
  (1992): the de-facto spec, including the runtime error codes. For example,
  `Round` rounds halves away from zero. The TP 5.0 and 6.0 User's Guides are
  on [bitsavers](https://archive.decromancer.ca/bitsavers.org/pdf/borland/turbo_pascal/);
  more in `notes/p2c.md`.
- [daelsepara/turbo-pascal-assembly](https://github.com/daelsepara/turbo-pascal-assembly):
  annotated disassembly of TP's System unit. `docs/library/RANDOM-ENGINE.md`,
  `RANDOM-INT.md`, `RANDOM-REAL.md`, `RANDOM-REAL-FPU.md` and `RANDOMIZE.md`
  show exactly how `Random`, `Random(n)` and `Randomize` work, which our
  runtime follows (`crates/ruscal_runtime/src/system.rs`).
- [J R Stockton, "Borland Pascal/Delphi Random"](https://people.cs.nycu.edu.tw/~tsaiwn/sisc/runtime_error_200_div_by_0/www.merlyn.demon.co.uk/pas-rand.htm):
  the `RandSeed` update (`134775813 * seed + 1`), test values, and how
  `Random` differs between TP, BP 7 (`{$N+}`) and Delphi.
- [Delphi's Random Number Generator](https://groups.google.com/g/borland.public.delphi.language.delphi.general/c/TedBrYcVMYQ)
  (borland.public.delphi newsgroup): the same algorithm, unchanged since
  Turbo Pascal.
- Free Pascal's scanner (`compiler/scanner.pas`): where `^` is a pointer
  symbol and where `^M` is a character, which our lexer copies (see
  `caret_is_control_char` in `crates/ruscal/src/lexer.rs`).
- `fpc -Mtp` itself, for `{$I-}`/`IOResult`, `Eof` on a file being written
  (runtime error 104), `Real` formatting and most run tests.
