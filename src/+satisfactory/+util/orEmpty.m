function v = orEmpty(s, field)
% OREMPTY  Feldwert oder [], wenn das Feld fehlt oder JSON-null war.
arguments
    s (1,1) struct
    field (1,1) string
end
if ~isfield(s, field) || isempty(s.(field))
    v = [];
else
    v = s.(field);
end
end
