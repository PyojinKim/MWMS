#### Headless GNU Octave image for MWMS (Kim, Li, Joo, "Quasi-Globally Optimal and Real-Time
#### Visual Compass in Manhattan Structured Environments", RA-L 2022).
####
#### MWMS is MATLAB code (no MATLAB here): it runs unmodified in GNU Octave 9.4 + Octave Forge "image"
#### (impyramid) and "optim" (lsqnonlin). MATLAB-only functions are replaced by shims in docker/octave_shims/
#### (optimoptions, vrrotvec2mat, integralImage, dcm2angle, and the Windows-only
#### estimateSurfaceNormalGradient_mex -> the repo's own estimateSurfaceNormalGradient.m).
#### The LSD line-detector MEX (addon/lsd_1.6, shipped only as .mexw64) is rebuilt for Octave.
####
#### Build (from the repository root):
####   docker build --progress=plain -t osrr/pyojinkim__mwms:demo .
#### Run the default demo (bundled ICL-NUIM of_kt0, 100 frames as in setupParams_ICL_NUIM.m;
#### prints per-frame rotation error, CM1/CM2/RMD and "[demo] RESULT: PASS|FAIL"):
####   docker run --rm --cpus=3 --name osrr_mwms osrr/pyojinkim__mwms:demo
#### Options (env, see docker/run_demo.sh): MWMS_FRAMES=100 MWMS_RMD_THRESHOLD=2.0
####   MWMS_DATA=<other TUM-format ICL-NUIM sequence> ; -e MWMS_OUT=/out -v $PWD/out:/out to keep
####   the estimated/true rotations (text + .mat).
FROM gnuoctave/octave:9.4.0

# image (impyramid); optim (lsqnonlin) needs struct + statistics; the current Forge statistics needs Octave >= 11,
# so pin statistics 1.6.7 (last release for Octave 9).
RUN octave-cli --eval "pkg install -forge struct; \
      pkg install https://github.com/gnu-octave/statistics/archive/refs/tags/release-1.6.7.tar.gz; \
      pkg install -forge optim; pkg install -forge image" \
 && octave-cli --eval "pkg list"

COPY . /opt/MWMS
# LSD line segment detector MEX for Octave (same sources as the repo's MEX_lsd_cmd.mexw64)
RUN mkdir -p /opt/mwms_mex && cd /opt/mwms_mex \
 && mkoctfile --mex -o MEX_lsd_cmd.mex \
        /opt/MWMS/MWMS_core/addon/lsd_1.6/Matlab/MEX/MEX_lsd_cmd.c /opt/MWMS/MWMS_core/addon/lsd_1.6/lsd.c \
        -I/opt/MWMS/MWMS_core/addon/lsd_1.6 \
 && chmod +x /opt/MWMS/docker/run_demo.sh \
 && useradd -m -s /bin/bash mwms

ENV OMP_NUM_THREADS=3 OPENBLAS_NUM_THREADS=3
USER mwms
WORKDIR /home/mwms
CMD ["/opt/MWMS/docker/run_demo.sh"]
