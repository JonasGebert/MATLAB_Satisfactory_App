classdef Building
    % BUILDING  Ein Produktions- oder Foerdergebaeude aus data/buildings.json.

    properties (SetAccess = immutable)
        Id              (1,1) string
        Name            (1,1) string
        NameDe          (1,1) string
        Category        (1,1) string
        PowerMW         (1,:) double   % skalar, oder [min max] bei variabler Leistung
        SomersloopSlots (1,1) double
        Ports           (1,1) struct   % beltIn, beltOut, pipeIn, pipeOut
        Verified        (1,1) logical
    end

    methods
        function obj = Building(id, name, nameDe, category, powerMW, slots, ports, verified)
            obj.Id = id; obj.Name = name; obj.NameDe = nameDe;
            obj.Category = category; obj.PowerMW = powerMW;
            obj.SomersloopSlots = slots; obj.Ports = ports; obj.Verified = verified;
        end

        function tf = hasVariablePower(obj)
            tf = numel(obj.PowerMW) > 1;
        end

        function p = nominalPowerMW(obj)
            % NOMINALPOWERMW  Rechenwert. Bei variabler Leistung der Mittelwert -
            %   diese Gebaeude sind fuer v1 ohnehin ausgeklammert.
            p = mean(obj.PowerMW);
        end
    end

    methods (Static)
        function obj = fromStruct(s)
            obj = satisfactory.data.Building( ...
                string(s.id), string(s.name), string(s.nameDe), string(s.category), ...
                double(s.powerMW(:)'), double(s.somersloopSlots), s.ports, ...
                logical(s.verified));
        end
    end
end
