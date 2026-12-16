function opts = optimoptions(~, varargin)
% Octave shim for MATLAB optimoptions (Optimization Toolbox): keeps the
% name/value pairs and maps them to an optimset structure for the optim package.
% 'Display','iter-detailed' is turned off to keep the demo log readable.
opts = optimset('Display', 'off');
for k = 1:2:numel(varargin)
    name = varargin{k};
    if strcmpi(name, 'Display')
        continue;
    end
    opts.(name) = varargin{k + 1};
end
end
