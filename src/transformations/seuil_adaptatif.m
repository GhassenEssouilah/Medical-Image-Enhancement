function [binaryImage, windowUsed, sensitivityUsed] = seuil_adaptatif(imageInput, windowSize, sensitivity)
%SEUIL_ADAPTATIF Local adaptive image binarization via adaptthresh.
%   [binaryImage, windowUsed, sensitivityUsed] = seuil_adaptatif(imageInput, windowSize, sensitivity)
%   computes a 2D logical binary segmentation using locally adaptive mean
%   thresholding (converting RGB inputs to luminance grayscale first).
%
%   Inputs:
%     imageInput  - 2D grayscale or MxNx3 RGB image (uint8, uint16, single, double).
%     windowSize  - Positive odd integer >= 3 (default: auto odd neighborhood size).
%     sensitivity - Scalar in [0, 1] for adaptthresh (default: 0.5).
%
%   Outputs:
%     binaryImage     - 2D logical mask matching [M N].
%     windowUsed      - Neighborhood size applied.
%     sensitivityUsed - Sensitivity applied.

    [workImg, meta] = prepareImage(imageInput, 'seuil_adaptatif');
    if meta.isRGB
        grayImg = rgb2gray(workImg);
    else
        grayImg = workImg;
    end

    [M, N] = size(grayImg);
    if nargin < 2 || isempty(windowSize)
        winDefault = 2 * floor(min(M, N) / 16) + 1;
        windowSize = min(max(winDefault, 3), 31);
    end
    if ~isscalar(windowSize) || ~isnumeric(windowSize) || ~isreal(windowSize) || ...
            ~isfinite(windowSize) || windowSize < 3 || mod(windowSize, 2) ~= 1 || ...
            floor(windowSize) ~= windowSize
        error('MedicalImageEnhancement:InvalidParameter', ...
            'seuil_adaptatif windowSize must be an odd integer scalar >= 3.');
    end

    if nargin < 3 || isempty(sensitivity)
        sensitivity = 0.5;
    end
    if ~isscalar(sensitivity) || ~isnumeric(sensitivity) || ~isreal(sensitivity) || ...
            ~isfinite(sensitivity) || sensitivity < 0 || sensitivity > 1
        error('MedicalImageEnhancement:InvalidParameter', ...
            'seuil_adaptatif sensitivity must be a finite scalar in [0, 1].');
    end

    windowUsed = double(windowSize);
    sensitivityUsed = double(sensitivity);

    if meta.isConstant
        binaryImage = false(M, N);
        return;
    end

    T = adaptthresh(grayImg, sensitivityUsed, ...
        'ForegroundPolarity', 'bright', ...
        'NeighborhoodSize', windowUsed, ...
        'Statistic', 'mean');
    binaryImage = imbinarize(grayImg, T);
end
