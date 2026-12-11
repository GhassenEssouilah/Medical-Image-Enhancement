function [filteredImage, windowUsed, qualityScore] = Median(imageInput, windowSize)
%MEDIAN Apply 2D median filtering to a grayscale or RGB image.
%   [filteredImage, windowUsed, qualityScore] = Median(imageInput, windowSize)
%   applies symmetric-padded medfilt2 per channel, preserving input class
%   and dimensions. Effective against salt-and-pepper impulse noise.
%
%   Inputs:
%     imageInput - 2D grayscale or MxNx3 RGB image (uint8, uint16, single, double).
%     windowSize - Positive odd integer scalar or [M N] (default: [3 3]).
%
%   Outputs:
%     filteredImage - Filtered image preserving input class and dimensions.
%     windowUsed    - Applied window size [M N] (or scalar if input scalar).
%     qualityScore  - No-reference BRISQUE score (NaN for small/constant images).

    [workImg, meta] = prepareImage(imageInput, 'Median');

    if nargin < 2 || isempty(windowSize)
        windowSize = 3;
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
            'Median windowSize must be a positive odd integer scalar or [M N] vector.');
    end

    winVec = double(winVec(:)');
    nChannels = size(workImg, 3);
    outWork = zeros(size(workImg));
    for c = 1:nChannels
        outWork(:, :, c) = medfilt2(workImg(:, :, c), winVec, 'symmetric');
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
