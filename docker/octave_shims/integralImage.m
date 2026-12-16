function J = integralImage(I)
% Octave shim for MATLAB integralImage (Image Processing Toolbox, upright):
% (M+1)x(N+1) summed-area table with a leading zero row and column.
J = zeros(size(I, 1) + 1, size(I, 2) + 1);
J(2:end, 2:end) = cumsum(cumsum(double(I), 1), 2);
end
