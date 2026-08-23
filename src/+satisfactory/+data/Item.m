classdef Item
    % ITEM  Ein Gegenstand oder Fluid aus data/items.json.

    properties (SetAccess = immutable)
        Id         (1,1) string
        Name       (1,1) string
        NameDe     (1,1) string
        Form       (1,1) string   % "solid" | "fluid" | "gas"
        Category   (1,1) string
        SinkPoints            double   % [] wenn unbekannt
        Verified   (1,1) logical
    end

    methods
        function obj = Item(id, name, nameDe, form, category, sinkPoints, verified)
            obj.Id = id; obj.Name = name; obj.NameDe = nameDe;
            obj.Form = form; obj.Category = category;
            obj.SinkPoints = sinkPoints; obj.Verified = verified;
        end

        function tf = isFluid(obj)
            tf = obj.Form ~= "solid";
        end

        function u = unit(obj)
            % UNIT  Beschriftung fuer die UI.
            if obj.isFluid(); u = "m^3/min"; else; u = "Items/min"; end
        end
    end

    methods (Static)
        function obj = fromStruct(s)
            obj = satisfactory.data.Item( ...
                string(s.id), string(s.name), string(s.nameDe), ...
                string(s.form), string(s.category), ...
                satisfactory.util.orEmpty(s, "sinkPoints"), logical(s.verified));
        end
    end
end
