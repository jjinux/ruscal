program PointerMemoryCast;
{ A type cast of an untyped Pointer's memory, written or read: Ruscal
  asks for a typed pointer instead (it used to crash). }
type
   TRec = record
      A, B: Integer;
   end;
   TWords = array[1..4] of Word;
var
   P: Pointer;
begin
   GetMem(P, SizeOf(TRec));
   TRec(P^).A := 3;
   WriteLn(TRec(P^).B);
   TWords(P^)[1] := 3;
end.
