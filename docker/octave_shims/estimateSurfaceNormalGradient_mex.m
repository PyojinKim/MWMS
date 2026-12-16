function [surfaceNormalVector, surfacePixelPoint] = estimateSurfaceNormalGradient_mex(imageCur, depthCur, cam, opts)
% Octave shim: the repo ships only a Windows MEX (.mexw64) generated from
% estimateSurfaceNormalGradient.m; the README says to use the .m version instead.
[surfaceNormalVector, surfacePixelPoint] = estimateSurfaceNormalGradient(imageCur, depthCur, cam, opts);
end
