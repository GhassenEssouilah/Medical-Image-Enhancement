function results = benchmarkFilters(imageSize, seed)
%BENCHMARKFILTERS Quantitative filter benchmark on synthetic phantom noise.
%   results = benchmarkFilters(imageSize, seed) evaluates all canonical
%   filters against controlled synthetic noise using the noise-free phantom
%   as ground truth. Reports PSNR before/after, SSIM before/after, and runtime.
%
%   Usage:
%     addpath(genpath('src')); addpath('examples');
%     results = benchmarkFilters(256, 42);

    if nargin < 1 || isempty(imageSize), imageSize = 256; end
    if nargin < 2 || isempty(seed),      seed = 42;       end

    rootDir = fileparts(fileparts(mfilename('fullpath')));
    addpath(genpath(fullfile(rootDir, 'src')));

    phantom = generateSyntheticPhantom(imageSize, seed);
    clean = phantom.clean;

    noiseModels = {'gaussian', 'saltPepper', 'poisson', 'speckle'};
    filters = {
        'Gaussian',       'sigma=1.0, [5 5]',          @(x) Gaussian(x, 1.0, [5 5]);
        'Median',         'window=[3 3]',              @(x) Median(x, 3);
        'Wiener',         'window=[5 5]',              @(x) Wiener(x, 5);
        'LowPassFilter',  'cutoff=0.25, order=2',      @(x) LowPassFilter(x, 0.25, 2);
        'AnisoDiffusion', 'iter=15, dt=0.20, auto-k',  @(x) anisotropic_diffusion_auto(x, 15, 0.20);
        'GaborFilter',    'lam=8, th=0, ar=0.5, s=2',  @(x) GaborFilter(x, 8, 0, 0.5, 2.0);
    };

    rows = struct([]);
    idx = 0;

    fprintf('\n=== Synthetic Phantom Filter Benchmark (size=%dx%d, seed=%d) ===\n', ...
        phantom.imageSize(1), phantom.imageSize(2), phantom.seed);
    fprintf('%-12s | %-15s | %9s | %9s | %8s | %8s | %8s | %s\n', ...
        'Noise', 'Filter', 'PSNR_In', 'PSNR_Out', 'SSIM_In', 'SSIM_Out', 'Time(s)', 'Parameters');
    fprintf('%s\n', repmat('-', 1, 108));

    for nIdx = 1:numel(noiseModels)
        mName = noiseModels{nIdx};
        noisy = phantom.(mName);
        psnrIn = psnr(noisy, clean);
        ssimIn = ssim(noisy, clean);

        for fIdx = 1:size(filters, 1)
            fName   = filters{fIdx, 1};
            fParams = filters{fIdx, 2};
            fHandle = filters{fIdx, 3};

            tStart = tic;
            out = fHandle(noisy);
            elapsed = toc(tStart);

            psnrOut = psnr(out, clean);
            ssimOut = ssim(out, clean);

            idx = idx + 1;
            rows(idx).NoiseModel = mName;
            rows(idx).Filter     = fName;
            rows(idx).Parameters = fParams;
            rows(idx).PSNR_In    = psnrIn;
            rows(idx).PSNR_Out   = psnrOut;
            rows(idx).Delta_PSNR = psnrOut - psnrIn;
            rows(idx).SSIM_In    = ssimIn;
            rows(idx).SSIM_Out   = ssimOut;
            rows(idx).Delta_SSIM = ssimOut - ssimIn;
            rows(idx).TimeSec    = elapsed;

            fprintf('%-12s | %-15s | %9.3f | %9.3f | %8.4f | %8.4f | %8.4f | %s\n', ...
                mName, fName, psnrIn, psnrOut, ssimIn, ssimOut, elapsed, fParams);
        end
        fprintf('%s\n', repmat('-', 1, 108));
    end

    results = struct();
    results.seed = phantom.seed;
    results.imageSize = phantom.imageSize;
    results.noiseParams = phantom.params;
    results.table = struct2table(rows);
end
