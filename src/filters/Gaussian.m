function [filteredImage, sigmaUsed, qualityScore] = Gaussian(imageInput, sigma, kernelSize)
%GAUSSIAN Apply 2D Gaussian smoothing to a grayscale or RGB image.
%   [filteredImage, sigmaUsed, qualityScore] = Gaussian(imageInput, sigma, kernelSize)
%   smooths each channel using a symmetric Gaussian kernel without tuning
%   against the noisy input image.
%
%   Inputs:
%     imageInput - 2D grayscale or MxNx3 RGB image (uint8, uint16, single, double).
%     sigma      - Positive finite standard deviation (default: 1.0).
%     kernelSize - Odd positive integer scalar or [H W] (default: [5 5]).
%
%   Outputs:
%     filteredImage - Filtered image preserving input class and dimensions.
%     sigmaUsed     - Standard deviation actually applied.
%     qualityScore  - No-reference BRISQUE score (NaN for small/constant images).

    [workImg, meta] = prepareImage(imageInput, 'Gaussian');

    if nargin < 2 || isempty(sigma)
        sigma = 1.0;
    end
    if ~isscalar(sigma) || ~isnumeric(sigma) || ~isreal(sigma) || ~isfinite(sigma) || sigma <= 0
        error('MedicalImageEnhancement:InvalidParameter', ...
            'Gaussian sigma must be a positive finite scalar.');
    end

    if nargin < 3 || isempty(kernelSize)
        kernelSize = [5 5];
    end
    if isscalar(kernelSize)
        kernelSize = [kernelSize kernelSize];
    end
    if ~isnumeric(kernelSize) || numel(kernelSize) ~= 2 || any(~isfinite(kernelSize)) || ...
            any(kernelSize < 1) || any(mod(kernelSize, 2) ~= 1) || any(floor(kernelSize) ~= kernelSize)
        error('MedicalImageEnhancement:InvalidParameter', ...
            'Gaussian kernelSize must be a positive odd integer scalar or 2-element vector.');
    end

    h = fspecial('gaussian', double(kernelSize), double(sigma));
    nChannels = size(workImg, 3);
    outWork = zeros(size(workImg));
    for c = 1:nChannels
        outWork(:, :, c) = imfilter(workImg(:, :, c), h, 'symmetric');
    end

    filteredImage = restoreImageType(outWork, meta, true);
    sigmaUsed = double(sigma);
    if nargout >= 3
        qualityScore = safeBrisque(outWork);
    end
end
