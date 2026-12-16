function [r1, r2, r3] = dcm2angle(dcm)
% Octave shim for MATLAB dcm2angle (Aerospace Toolbox), default 'ZYX' sequence.
r1 = atan2(dcm(1,2), dcm(1,1));
r2 = -asin(max(-1, min(1, dcm(1,3))));
r3 = atan2(dcm(2,3), dcm(3,3));
end
