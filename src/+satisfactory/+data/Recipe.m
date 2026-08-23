classdef Recipe
    % RECIPE  Ein Rezept aus data/recipes.json.
    %   amount ist die Menge pro Durchlauf. Die Umrechnung auf Raten passiert
    %   ausschliesslich hier - siehe CLAUDE.md, Regel 3.

    properties (SetAccess = immutable)
        Id          (1,1) string
        Name        (1,1) string
        NameDe      (1,1) string
        BuildingId  (1,1) string
        DurationSec (1,1) double
        Alternate   (1,1) logical
        Inputs      (1,:) struct   % Felder: item, amount
        Outputs     (1,:) struct
        Verified    (1,1) logical
    end

    methods
        function obj = Recipe(id, name, nameDe, buildingId, durationSec, alternate, ...
                              inputs, outputs, verified)
            obj.Id = id; obj.Name = name; obj.NameDe = nameDe;
            obj.BuildingId = buildingId; obj.DurationSec = durationSec;
            obj.Alternate = alternate; obj.Inputs = inputs; obj.Outputs = outputs;
            obj.Verified = verified;
        end

        function t = inputRates(obj)
            t = obj.toRates(obj.Inputs);
        end

        function t = outputRates(obj)
            t = obj.toRates(obj.Outputs);
        end

        function t = netRates(obj)
            % NETRATES  Ausgabe minus Eingabe je Item, Items/min pro Maschine bei 100 %.
            %   Das ist genau eine Spalte der Stoechiometriematrix des Solvers.
            in  = obj.inputRates();
            out = obj.outputRates();
            ids = unique([in.item, out.item], "stable");
            t = struct("item", cell(1, numel(ids)), "rate", cell(1, numel(ids)));
            for k = 1:numel(ids)
                t(k).item = ids(k);
                t(k).rate = sumRate(out, ids(k)) - sumRate(in, ids(k));
            end

            function s = sumRate(entries, id)
                if isempty(entries); s = 0; return; end
                s = sum([entries(strcmp([entries.item], id)).rate]);
                if isempty(s); s = 0; end
            end
        end

        function p = primaryOutput(obj)
            p = string(obj.Outputs(1).item);
        end
    end

    methods (Access = private)
        function t = toRates(obj, entries)
            n = numel(entries);
            t = struct("item", cell(1, n), "rate", cell(1, n));
            factor = satisfactory.model.Constants.SECONDS_PER_MINUTE / obj.DurationSec;
            for k = 1:n
                t(k).item = string(entries(k).item);
                t(k).rate = double(entries(k).amount) * factor;
            end
        end
    end

    methods (Static)
        function obj = fromStruct(s)
            obj = satisfactory.data.Recipe( ...
                string(s.id), string(s.name), string(s.nameDe), string(s.building), ...
                double(s.durationSec), logical(s.alternate), ...
                satisfactory.util.toStructArray(s.inputs), ...
                satisfactory.util.toStructArray(s.outputs), ...
                logical(s.verified));
        end
    end
end
