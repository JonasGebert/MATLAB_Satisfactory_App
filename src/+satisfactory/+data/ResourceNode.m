classdef ResourceNode
    % RESOURCENODE  Node-Ausstattung einer Ressource auf der Standardkarte.

    properties (SetAccess = immutable)
        Id               (1,1) string
        Extractor        (1,1) string
        Nodes            (1,1) struct   % impure, normal, pure (leer bei Wasser)
        MaxRatePerMinute          double
        Verified         (1,1) logical
    end

    methods
        function obj = ResourceNode(id, extractor, nodes, maxRate, verified)
            obj.Id = id; obj.Extractor = extractor; obj.Nodes = nodes;
            obj.MaxRatePerMinute = maxRate; obj.Verified = verified;
        end

        function n = nodeCount(obj, purity)
            arguments
                obj
                purity (1,1) string {mustBeMember(purity, ["impure" "normal" "pure"])}
            end
            if isempty(fieldnames(obj.Nodes)); n = Inf; return; end
            n = obj.Nodes.(purity);
        end
    end

    methods (Static)
        function obj = fromStruct(s)
            nodes = struct();
            if isstruct(s.nodes); nodes = s.nodes; end
            obj = satisfactory.data.ResourceNode( ...
                string(s.id), string(s.extractor), nodes, ...
                satisfactory.util.orEmpty(s, "maxRatePerMinute"), logical(s.verified));
        end
    end
end
