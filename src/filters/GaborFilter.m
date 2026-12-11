function [filteredImage, wavelengthUsed, orientationUsed, aspectRatioUsed, sigmaUsed, qualityScore] = GaborFilter(imageInput, wavelength, orientationDeg, aspectRatio, sigma)
%GABORFILTER Apply an oriented 2D Gabor bandpass filter to an image.
%   Computes a zero-DC-balanced real 2D Gabor kernel and normalizes the
%   bandpass response safely into [0, 1] per channel (zero output on
%   constant images). Preserves input dimensions and class.
%
%   NOTE: Gabor filtering is an oriented texture/edge feature extractor rather
%   than a general denoising filter; intensity fidelity metrics (PSNR/SSIM vs.
%   clean intensity image) are expected to be lower than smoothing filters.

    [workImg, meta] = prepareImage(imageInput, 'GaborFilter');

    if nargin < 2 || isempty(wavelength),     wavelength = 8.0;     end
    if nargin < 3 || isempty(orientationDeg), orientationDeg = 0.0; end
    if nargin < 4 || isempty(aspectRatio),    aspectRatio = 0.5;    end
    if nargin < 5 || isempty(sigma),          sigma = 2.0;          end

    params = [wavelength, aspectRatio, sigma];
    if any(~isnumeric([params, orientationDeg])) || any(~isreal([params, orientationDeg])) || ...
            any(~isfinite([params, orientationDeg])) || any(params <= 0)
        error('MedicalImageEnhancement:InvalidParameter', ...
            'GaborFilter wavelength, aspectRatio, and sigma must be positive finite scalars; orientationDeg must be finite.');
    end

    lambda = double(wavelength);
    theta = double(orientationDeg) * pi / 180.0;
    gamma = double(aspectRatio);
    bw = double(sigma);

    halfSize = min(max(ceil(3.0 * bw), 2), 60);
    [x, y] = meshgrid(-halfSize:halfSize, -halfSize:halfSize);
    X_theta = x * cos(theta) + y * sin(theta);
    Y_theta = -x * sin(theta) + y * cos(theta);

    kernel = exp(-(X_theta.^2 + (gamma^2) * (Y_theta.^2)) / (2 * bw^2)) .* cos(2 * pi * X_theta / lambda);
    % Zero-mean balance and L1 normalize so response remains bounded
    kernel = kernel - mean(kernel(:));
    kNorm = sum(abs(kernel(:)));
    if kNorm > eps
        kernel = kernel / kNorm;
    end

    nChannels = size(workImg, 3);
    outWork = zeros(size(workImg));
    for c = 1:nChannels
        if meta.isConstant
            outWork(:, :, c) = zeros(size(workImg(:, :, c)));
        else
            resp = imfilter(workImg(:, :, c), kernel, 'symmetric');
            rMin = min(resp(:));
            rMax = max(resp(:));
            if (rMax - rMin) > 1e-10
                outWork(:, :, c) = (resp - rMin) / (rMax - rMin);
            else
                outWork(:, :, c) = zeros(size(resp));
            end
        end
    end

    filteredImage = restoreImageType(outWork, meta, true);
    wavelengthUsed = lambda;
    orientationUsed = double(orientationDeg);
    aspectRatioUsed = gamma;
    sigmaUsed = bw;
    if nargout >= 6
        qualityScore = safeBrisque(outWork);
    end
end
