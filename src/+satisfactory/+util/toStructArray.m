function a = toStructArray(x)
% TOSTRUCTARRAY  Normalisiert jsondecode-Ausgaben auf ein 1xN struct-Array.
%   jsondecode liefert ein cell-Array statt eines struct-Arrays, sobald ein Feld
%   nicht in allen Objekten dieselbe Groesse hat - etwa "stackSize": null bei
%   Fluiden neben Zahlen bei Feststoffen. Ohne diese Normalisierung bricht jeder
%   Zugriff der Form [x.feld] genau dann, wenn die Daten wachsen.
if isempty(x)
    a = struct([]);
    return
end

if ~iscell(x)
    a = reshape(x, 1, []);
    return
end

n = numel(x);

% Feldnamen in Reihenfolge des ersten Auftretens sammeln.
% Bewusst kein unique() auf einem cell-Array: unique verlangt cellstr,
% ein cell aus string-Arrays wirft MATLAB:UNIQUE:InputClass.
allFields = string.empty(1, 0);
for k = 1:n
    f = string(fieldnames(x{k}))';
    allFields = [allFields, f(~ismember(f, allFields))]; %#ok<AGROW>
end

% Jedes Element auf dieselbe Feldmenge und -reihenfolge bringen,
% damit [c{:}] ein sauberes struct-Array ergibt.
c = cell(1, n);
for k = 1:n
    s = struct();
    for f = allFields
        if isfield(x{k}, f)
            s.(f) = x{k}.(f);
        else
            s.(f) = [];
        end
    end
    c{k} = s;
end
a = [c{:}];
end
