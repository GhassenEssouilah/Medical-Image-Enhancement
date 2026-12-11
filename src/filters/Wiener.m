function [filteredImage, windowUsed, qualityScore] = Wiener(imageInput, windowSize)
%WIENER Apply adaptive 2D local Wiener filtering to a grayscale or RGB image.
%   [filteredImage, windowUsed, qualityScore] = Wiener(imageInput, windowSize)
%   applies local minimum-MSE wiener2 filtering per channel while preserving
%   input class and dimensions.
%
%   Inputs:
%     imageInput - 2D grayscale or MxNx3 RGB image (uint8, uint16, single, double).
%     windowSize - Positive odd integer scalar or [M N] (default: 5).
%
%   Outputs:
%     filteredImage - Filtered image preserving input class and dimensions.
%     windowUsed    - Applied window size.
%     qualityScore  - No-reference BRISQUE score (NaN for small/constant images).

    [workImg, meta] = prepareImage(imageInput, 'Wiener');

    if nargin < 2 || isempty(windowSize)
        windowSize = 5;
    end
    if isscalar(windowSize)
        winVec = [windowSize windowSize];
        returnScalar = true;
    else
        winVec = windowSize;
        returnScalar = false;
    end

    if ~isnumeric(winVec) || ~isreal(winVec) || numel(winVec) ~= 2 || any(~isfinite(winVec)) || ...
            any(winVec < 1) || any(mod(winVec, 2) ~= 1) || any(floor(winVec) ~= winVec)
        error('MedicalImageEnhancement:InvalidParameter', ...
            'Wiener windowSize must be a positive odd integer scalar or [M N] vector.');
    end

    winVec = double(winVec(:)');
    nChannels = size(workImg, 3);
    outWork = zeros(size(workImg));
    for c = 1:nChannels
        if meta.isConstant
            outWork(:, :, c) = workImg(:, :, c);
        else
            outWork(:, :, c) = wiener2(workImg(:, :, c), winVec);
        end
    end

    filteredImage = restoreImageType(outWork, meta, true);
    if returnScalar
        windowUsed = winVec(1);
    else
        windowUsed = winVec;
    end
    if nargout >= 3
        qualityScore = safeBrisque(outWork);
    end
end
