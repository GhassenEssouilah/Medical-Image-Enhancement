function phantom = generateSyntheticPhantom(imageSize, seed)
%GENERATESYNTHETICPHANTOM Create deterministic synthetic phantom and noisy pairs.
%   phantom = generateSyntheticPhantom(imageSize, seed) builds a synthetic
%   2D grayscale medical-like test phantom (non-clinical) with smooth regions,
%   circular/elliptical structures, fine vessel-like edges, explicit ROI masks,
%   and controlled noise realizations (Gaussian, salt-and-pepper, Poisson,
%   speckle) using a fixed random seed.
%
%   Inputs:
%     imageSize - Scalar or [H W] >= 64 (default: 256).
%     seed      - Non-negative integer RNG seed (default: 42).
%
%   Output struct fields:
%     clean, gaussian, saltPepper, poisson, speckle, signalMask, noiseMask,
%     seed, imageSize, params, note

    if nargin < 1 || isempty(imageSize)
        imageSize = [256 256];
    elseif isscalar(imageSize)
        imageSize = [imageSize imageSize];
    end
    if ~isnumeric(imageSize) || numel(imageSize) ~= 2 || any(imageSize < 64) || any(floor(imageSize) ~= imageSize)
        error('MedicalImageEnhancement:InvalidParameter', ...
            'generateSyntheticPhantom imageSize must be integers >= 64.');
    end

    if nargin < 2 || isempty(seed)
        seed = 42;
    end
    if ~isscalar(seed) || ~isnumeric(seed) || ~isfinite(seed) || seed < 0 || floor(seed) ~= seed
        error('MedicalImageEnhancement:InvalidParameter', ...
            'generateSyntheticPhantom seed must be a non-negative integer.');
    end

    M = double(imageSize(1));
    N = double(imageSize(2));
    [X, Y] = meshgrid(linspace(-1, 1, N), linspace(-1, 1, M));

    % Smooth low-intensity background
    clean = repmat(0.08, M, N);

    % Outer body ellipse with subtle smooth anatomical gradient
    bodyMask = ((X / 0.78).^2 + (Y / 0.64).^2) <= 1.0;
    clean(bodyMask) = 0.32 + 0.06 * (1.0 - (X(bodyMask).^2 + Y(bodyMask).^2));

    % Primary circular high-contrast structure + concentric inner core
    c1Dist = hypot(X + 0.25, Y + 0.08);
    circle1 = c1Dist <= 0.22;
    core1   = c1Dist <= 0.10;
    clean(circle1) = 0.78;
    clean(core1)   = 0.54;

    % Secondary rotated ellipse
    theta = pi / 6;
    xr = (X - 0.28) * cos(theta) + (Y - 0.05) * sin(theta);
    yr = -(X - 0.28) * sin(theta) + (Y - 0.05) * cos(theta);
    ellipse2 = ((xr / 0.22).^2 + (yr / 0.12).^2) <= 1.0;
    clean(ellipse2) = 0.62;

    % Small bright focal target and dark focal cavity
    focalBright = hypot(X - 0.12, Y + 0.30) <= 0.07;
    focalDark   = hypot(X + 0.05, Y - 0.28) <= 0.08;
    clean(focalBright) = 0.90;
    clean(focalDark)   = 0.18;

    % Fine thin linear structures (edges & small details)
    line1 = bodyMask & (abs(Y - (0.35 * X + 0.20)) < 0.014) & (X > -0.45 & X < 0.45);
    line2 = bodyMask & (abs(X - 0.02) < 0.012) & (Y > -0.42 & Y < 0.12);
    clean(line1) = 0.72;
    clean(line2) = 0.20;

    clean = min(max(clean, 0.0), 1.0);

    % Explicit ROI masks for CNR testing
    signalMask = circle1 & ~core1;
    noiseMask  = (~bodyMask) & (abs(X) < 0.85) & (abs(Y) < 0.85);

    % Deterministic noise models
    prevRng = rng;
    cleanupObj = onCleanup(@() rng(prevRng));
    rng(double(seed), 'twister');

    gaussVar = 0.004;
    gaussianImg = imnoise(clean, 'gaussian', 0.0, gaussVar);

    spDensity = 0.05;
    saltPepperImg = imnoise(clean, 'salt & pepper', spDensity);

    % Scale intensity by photon count lambdaScale for realistic Poisson SNR on uint16
    poissonScale = 80.0;
    countsIn = uint16(round(clean * poissonScale));
    poissonImg = min(max(double(imnoise(countsIn, 'poisson')) / poissonScale, 0.0), 1.0);

    speckleVar = 0.04;
    speckleImg = imnoise(clean, 'speckle', speckleVar);

    clear cleanupObj;

    phantom = struct();
    phantom.clean       = clean;
    phantom.gaussian    = gaussianImg;
    phantom.saltPepper  = saltPepperImg;
    phantom.poisson     = poissonImg;
    phantom.speckle     = speckleImg;
    phantom.signalMask  = signalMask;
    phantom.noiseMask   = noiseMask;
    phantom.seed        = double(seed);
    phantom.imageSize   = [M N];
    phantom.params      = struct('gaussVar', gaussVar, 'saltPepperDensity', spDensity, ...
                                 'poissonPhotonScale', poissonScale, 'speckleVar', speckleVar);
    phantom.note        = 'Synthetic non-clinical test phantom generated programmatically.';
end
