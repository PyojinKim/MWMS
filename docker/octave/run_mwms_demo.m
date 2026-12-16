function run_mwms_demo(coreDir, datasetPath, M, outDir, rmdThreshold)
% Headless Octave driver for MWMS (Kim, Li, Joo, RA-L 2022) on ICL-NUIM of_kt0.
% Follows MWMS_core/main_script_ICL_NUIM.m (expCase 1) step by step, without
% figures, and prints the paper's error metrics (CM1, CM2, RMD).
if nargin < 5, rmdThreshold = 2.0; end
% Interval_Stabbing/*.m have GBK-encoded (Chinese) comments; read sources as Latin-1
% so Octave does not warn about invalid UTF-8 on every call.
__mfile_encoding__('iso-8859-1');
pkg load optim;
pkg load image;
rand('state', 0);
cd(coreDir);
addpath(genpath(coreDir));
imInit = 1;

rawICLNUIMdataset = rawICLNUIMdataset_load(datasetPath);
ICLNUIMdataset = getSyncTUMRGBDdataset(rawICLNUIMdataset, imInit, M);
optsMWMS = load_param_MWMS;
cam = initialize_cam_TUM_RGBD(ICLNUIMdataset, optsMWMS.imagePyramidLevel);

% ground truth
R_gc_true = zeros(3, 3, M);
for k = 1:M
    R_gc_true(:,:,k) = q2r(ICLNUIMdataset.vicon.q_gc_Sync(:,k));
end

% MWMS tracking
systemInited_MWMS = false;
R_gc1 = R_gc_true(:,:,1);
R_gc_MWMS = zeros(3, 3, M);
R_gc_MWMS(:,:,1) = R_gc1;
R_cM_MWMS = cell(1, M);
vpInfo_MWMS = cell(1, M);
pNV_MWMS = cell(1, M);
frameTime = zeros(1, M);
for imgIdx = 1:M
    imageCurForLine = getImgInTUMRGBDdataset(datasetPath, ICLNUIMdataset, cam, imgIdx, 'gray');
    imageCurForMW = getImgInTUMRGBDdataset(datasetPath, ICLNUIMdataset, cam, imgIdx, 'rgb');
    depthCurForMW = getImgInTUMRGBDdataset(datasetPath, ICLNUIMdataset, cam, imgIdx, 'depth');
    [imageCurForMW, depthCurForMW] = getImgPyramid(imageCurForMW, depthCurForMW, optsMWMS.imagePyramidLevel);
    t0 = tic;
    if (~systemInited_MWMS)
        [R_cM, vpInfo, pNV] = seekManhattanWorld(imageCurForLine, imageCurForMW, depthCurForMW, cam, optsMWMS);
        R_gM = R_gc1 * R_cM;
        systemInited_MWMS = true;
    else
        [R_cM, vpInfo, pNV] = trackManhattanWorld(R_cM, pNV, imageCurForLine, imageCurForMW, depthCurForMW, cam, optsMWMS);
        R_cM_MWMS{imgIdx} = R_cM;
        vpInfo_MWMS{imgIdx} = vpInfo;
        pNV_MWMS{imgIdx} = pNV;
        R_gc_MWMS(:,:,imgIdx) = R_gM / R_cM;
    end
    frameTime(imgIdx) = toc(t0);
    rmd = acos(max(-1, min(1, (trace(R_gc_true(:,:,imgIdx).' * R_gc_MWMS(:,:,imgIdx)) - 1) / 2))) * 180 / pi;
    printf('[mwms] frame %3d/%d  lines(VP1/VP2/VP3)=%d/%d/%d  rotation error %.3f deg  (%.2f s)\n', ...
        imgIdx, M, vpInfo(1).n, vpInfo(2).n, vpInfo(3).n, rmd, frameTime(imgIdx));
    fflush(stdout);
end

% error metrics (as in main_script_ICL_NUIM.m)
R_cM_true = cell(1, M);
for k = 1:M
    R_cM_true{k} = R_gc_true(:,:,k) \ R_gM;
end
[CM1_RMSE_MWMS, CM1_MWMS] = computeConsistencyMeasure1(R_cM_true, vpInfo_MWMS, cam);
[CM2_RMSE_MWMS, CM2_MWMS] = computeConsistencyMeasure2(R_cM_true, vpInfo_MWMS, cam);
[RMD_MEAN_MWMS, RMD_MWMS] = computeRotationMatrixDifference(R_gc_true, R_gc_MWMS);
RMD_MWMS = real(RMD_MWMS);

printf('[result] frames=%d CM1_RMSE=%.3f deg CM2_RMSE=%.3f px RMD_mean=%.3f deg RMD_max=%.3f deg mean_time=%.2f s/frame\n', ...
    M, CM1_RMSE_MWMS, CM2_RMSE_MWMS, mean(RMD_MWMS), max(RMD_MWMS), mean(frameTime));

if ~isempty(outDir)
    if ~exist(outDir, 'dir'), mkdir(outDir); end
    est = reshape(R_gc_MWMS, 9, M).';
    gt = reshape(R_gc_true, 9, M).';
    dlmwrite(fullfile(outDir, 'R_gc_MWMS.txt'), est, ' ');
    dlmwrite(fullfile(outDir, 'R_gc_true.txt'), gt, ' ');
    dlmwrite(fullfile(outDir, 'RMD_deg.txt'), RMD_MWMS(:), ' ');
    save('-v7', fullfile(outDir, 'MWMS.mat'), 'R_gc_MWMS', 'R_gc_true', 'RMD_MWMS', 'CM1_MWMS', 'CM2_MWMS');
    printf('[mwms] results written to %s\n', outDir);
end

if all(isfinite(RMD_MWMS)) && mean(RMD_MWMS) < rmdThreshold
    printf('[demo] RESULT: PASS (mean rotation error %.3f deg < %.1f deg over %d frames)\n', mean(RMD_MWMS), rmdThreshold, M);
else
    printf('[demo] RESULT: FAIL (mean rotation error %.3f deg, threshold %.1f deg)\n', mean(RMD_MWMS), rmdThreshold);
    exit(1);
end
end
