---
venue: RAL
year: 2022
repo: PyojinKim__MWMS
url: https://github.com/PyojinKim/MWMS
commit: a8b748e
paper: Quasi-Globally Optimal and Real-Time Visual Compass in Manhattan Structured Environments
languages: MATLAB, C (LSD MEX)
ros: none
upstream_docker: none
replication_files: Dockerfile, docker/run_demo.sh, docker/octave/run_mwms_demo.m, docker/octave_shims/{optimoptions,vrrotvec2mat,integralImage,dcm2angle,boolean,estimateSurfaceNormalGradient_mex}.m
base_image: gnuoctave/octave:9.4.0
gpu_required: "no"
data: bundled (ICL-NUIM of_kt0, first 100 RGB-D frames, 66 MB)
demo: "Headless Octave run of the repo's main_script_ICL_NUIM.m pipeline (no figures): MWMS 3-DoF camera orientation tracking on 100 ICL-NUIM of_kt0 frames, CM1/CM2/RMD metrics vs ground truth"
run_command: "docker build --progress=plain -t osrr/pyojinkim__mwms:demo . && docker run --rm --cpus=3 osrr/pyojinkim__mwms:demo"
result: partial
result_detail: "ICL-NUIM of_kt0 (bundled 100 frames): all 100 frames tracked, no re-initialisation; RMD mean 0.109 deg / max 0.247 deg, CM1 RMSE 0.092 deg, CM2 RMSE 0.128 px; RESULT PASS (threshold 2 deg); ~10 s/frame in Octave (not real-time); other ICL-NUIM/TUM sequences and the paper's tables not run"
fixes: GNU Octave 9.4 + Forge image/optim instead of MATLAB; Forge statistics needs Octave >= 11 -> pinned statistics 1.6.7 for optim; LSD MEX rebuilt for Octave from addon/lsd_1.6 sources (only .mexw64 shipped); Windows-only estimateSurfaceNormalGradient_mex -> repo's .m version (as README suggests); shims for optimoptions, vrrotvec2mat, integralImage, dcm2angle, boolean; GBK comments in Interval_Stabbing -> read sources as Latin-1; SaveDir undefined in main script -> driver writes to MWMS_OUT/tempdir
image_size: 4.5 GB
build_minutes: 5
work_minutes: 75
date: "2026-12-16"
---

## Summary

MWMS estimates drift-free 3-DoF camera orientation with respect to the Manhattan frame from RGB-D
images. It first finds the vertical dominant direction (dominant plane normal from depth: 2-DoF).
It then finds the remaining rotation angle by interval max stabbing over LSD line normals
("Mine-and-Stab"), and refines it with Levenberg-Marquardt on line-to-vanishing-point distances.

The repository is a MATLAB example on 100 bundled ICL-NUIM `of_kt0` frames. It runs in GNU Octave
9.4 without changes to any tracked file. The Docker setup adds Forge `image` and `optim`, rebuilds
the LSD MEX from the shipped C sources, and adds six small shims for MATLAB-only functions. A
headless driver follows `main_script_ICL_NUIM.m` step by step without figures.

Results on all 100 frames: every frame was tracked, with no plane re-initialisation. The mean
rotation error (RMD) was 0.109 deg and the maximum 0.247 deg. CM1 RMSE was 0.092 deg and CM2 RMSE
0.128 px.

The result is `partial` for three reasons:
- Only the bundled 100-frame example ran. The paper's tables, which cover the full ICL-NUIM and
  TUM RGB-D sequences and other baselines, were not reproduced.
- The real-time claim does not hold here. Octave takes about 10 s per frame, because it uses the
  interpreted surface-normal `.m` instead of the MATLAB MEX and Octave loops are slow.
- The numbers were not compared with the paper's tables.

## Repository

- `MWMS_core/` holds the MATLAB code. `main_script_ICL_NUIM.m` is the entry point,
  `setupParams_ICL_NUIM.m` sets the dataset path and frame count, and `load_param_MWMS.m` holds the
  parameters. `seekManhattanWorld.m` handles the first frame and `trackManhattanWorld.m` the frames
  after it. Also here: `ManhattanMaxStabbingIntervals.m`, `Interval_Stabbing/`,
  `refineOrthogonalParallelLines.m` (`lsqnonlin`), and the metrics `computeConsistencyMeasure1/2.m`
  and `computeRotationMatrixDifference.m`.
- `MWMS_core/addon/lsd_1.6/` holds the LSD C sources. Only a Windows MEX is shipped.
- `ICL-NUIMdataset/of_kt0/` holds 100 RGB-D frames in TUM format, plus ground truth.
- Tested by the authors on MATLAB R2020a on Windows. There are no Docker files upstream.

## Steps

1. Read the README and the main script. MATLAB-only pieces found: `estimateSurfaceNormalGradient_mex`
   (`.mexw64` only), `MEX_lsd_cmd` (`.mexw64` only), `optimoptions`/`lsqnonlin`, `vrrotvec2mat`,
   `integralImage`, `dcm2angle`, and later `boolean` and `impyramid`. `SaveDir` is used but never
   defined.
2. Wrote the `Dockerfile` on `gnuoctave/octave:9.4.0` (the image was already on the host).
   `pkg install -forge statistics` failed: `statistics needs octave >= 11.1.0`. Fixed by pinning
   statistics 1.6.7 from the GitHub release tarball, after which `optim` installed.
3. First run failed with `'impyramid' undefined` from `getImgPyramid`. Added Forge `image`.
4. Second run printed `warning: Invalid UTF-8 byte sequences have been replaced` many times. The
   cause is GBK (Chinese) comments in `Interval_Stabbing/computeThetaInterval.m`. Fixed with
   `__mfile_encoding__('iso-8859-1')` in the driver. The run then failed with `'boolean' undefined`
   in `clusterManhattanMaxStabbingLines.m`; fixed with a shim (`logical`).
5. A 5-frame test passed: RMD mean 0.098 deg. The first frame takes about 73 s (RANSAC plane
   initialisation in interpreted loops); later frames take about 10 s each.
6. Ran the full 100 frames, which took 17m46s wall time with `--cpus=3`. Then made `grep` in
   `run_demo.sh` line-buffered so progress shows live, rebuilt, and re-checked 3 frames on the
   baked image, running as the non-root user `mwms`.

All containers ran with `--cpus=3 -e NVIDIA_VISIBLE_DEVICES=void`. There is no parallel build
step: the only compiled code is one `mkoctfile` call, and Forge packages compile serially. GPU
not used.

## Result

```
[demo] MWMS on /opt/MWMS/ICL-NUIMdataset/of_kt0, 100 frames, output in /tmp/tmp.DJ8Fc5NNFw
[mwms] frame   1/100  lines(VP1/VP2/VP3)=3/2/0  rotation error 0.000 deg  (76.24 s)
[mwms] frame   2/100  lines(VP1/VP2/VP3)=4/1/0  rotation error 0.083 deg  (9.20 s)
...
[mwms] frame  99/100  lines(VP1/VP2/VP3)=4/2/0  rotation error 0.244 deg  (9.85 s)
[mwms] frame 100/100  lines(VP1/VP2/VP3)=5/3/0  rotation error 0.181 deg  (9.96 s)
[result] frames=100 CM1_RMSE=0.092 deg CM2_RMSE=0.128 px RMD_mean=0.109 deg RMD_max=0.247 deg mean_time=10.56 s/frame
[demo] RESULT: PASS (mean rotation error 0.109 deg < 2.0 deg over 100 frames)
```

No "Lost tracking" re-initialisation happened. There were no errors and, after the encoding fix,
no warnings. Frame 1 has zero error by construction: as in the original script, the Manhattan
frame is anchored to the ground-truth pose of frame 1.

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/PyojinKim__MWMS.git
cd PyojinKim__MWMS
docker build --progress=plain -t osrr/pyojinkim__mwms:demo .
docker run --rm --cpus=3 --name osrr_mwms osrr/pyojinkim__mwms:demo
# fewer frames / keep results:
docker run --rm -e MWMS_FRAMES=10 -e MWMS_OUT=/out -v <out>:/out osrr/pyojinkim__mwms:demo
```

If the `<out>` directory is mounted, it must be writable by the container user (uid 1000).
To use another ICL-NUIM sequence in TUM format (`associations.txt`, `groundtruth.txt`, `rgb/`,
`depth/`), mount it and set `-e MWMS_DATA=<path>`. Note that the depth scale factor is set in
`rawICLNUIMdataset_load.m`.

## Limitations / notes

- Not real-time. Octave runs at about 10 s per frame, against the paper's real-time MATLAB/MEX
  implementation. The surface-normal step uses the repo's interpreted `.m` file, as the README
  allows for systems without the Windows MEX. RANSAC initialisation takes about 75 s.
- Only the bundled 100-frame `of_kt0` subset ran. The full ICL-NUIM and TUM RGB-D sequences, the
  comparisons with other methods, and the paper's tables were not reproduced.
- `lsqnonlin` comes from Octave Forge `optim`, not the MATLAB Optimization Toolbox. Its
  `Algorithm` option is passed through, and Display is turned off.
- The shims re-implement MATLAB semantics: Rodrigues formula for `vrrotvec2mat`, a zero-padded
  summed-area table for `integralImage`, and the ZYX sequence for `dcm2angle`. `dcm2angle` is
  only used by the original main script, not by the driver.
- The 2 deg pass threshold is an OSRR choice. It is not from the paper.

## Reviewer note (main session, 2026-12-16)
Partial confirmed. Only the bundled 100-frame ICL-NUIM of_kt0 sample ran, in Octave rather than MATLAB, with the .m surface-normal fallback instead of the Windows MEX. It took about 10 s per frame, so the paper's real-time claim could not be tested. The other ICL-NUIM and TUM sequences were not run, and the numbers were not compared with the paper's tables.
