program SizeofCase;
{ A case on SizeOf: the Rust keeps the type's name, not the number it
  comes to. }
type
   TRec = record
      A: Integer;
      B: Integer;
   end;
begin
   case SizeOf(TRec) of
      2: WriteLn('two');
      4: WriteLn('four');
      else
         WriteLn('other');
   end;
   case SizeOf(TRec) * 2 of
      8: WriteLn('eight');
      else
         WriteLn('other');
   end;
end.
