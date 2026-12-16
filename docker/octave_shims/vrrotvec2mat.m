function R = vrrotvec2mat(r)
% Octave shim for MATLAB vrrotvec2mat (Simulink 3D Animation):
% r = [axis(3); angle] -> 3x3 rotation matrix (Rodrigues formula).
r = r(:);
ax = r(1:3) / norm(r(1:3));
th = r(4);
S = [0 -ax(3) ax(2); ax(3) 0 -ax(1); -ax(2) ax(1) 0];
R = eye(3) + sin(th) * S + (1 - cos(th)) * (S * S);
end
