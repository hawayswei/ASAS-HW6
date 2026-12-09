function Es = PQSpreadCB (E, Ver)
%PQSPREADCB Case-fix alias for Kabal's PQspreadCB.m (PQeval.m calls it as PQSpreadCB,
%   which fails on case-sensitive MATLAB function lookup). ASAS HW6 shim.
Es = PQspreadCB (E, Ver);
end
