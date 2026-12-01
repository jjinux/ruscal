program CaseSelectorRange;
{ A constant selector past LongInt: TP took it for a Real; Ruscal used to
  pass it on to rustc, which refused it. }
begin
   case 3000000000 of
      1: WriteLn('one');
   end;
end.
