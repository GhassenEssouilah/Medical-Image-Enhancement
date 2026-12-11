function [transformedImage, cUsed, qualityScore] = transformationLogarithmique(imageInput, c)
%TRANSFORMATIONLOGARITHMIQUE Apply normalized logarithmic contrast compression.
%   [transformedImage, cUsed, qualityScore] = transformationLogarithmique(imageInput, c)
%   applies I_out = clip(c * log(1 + I) / log(2), 0, 1) on [0, 1]-scaled
%   intensities, so scaling gain c directly modulates the output intensity
%   without being cancelled by post-normalization.

    [workImg, meta] = prepareImage(imageInput, 'transformationLogarithmique');

    if nargin < 2 || isempty(c)
        c = 1.0;
    end
    if ~isscalar(c) || ~isnumeric(c) || ~isreal(c) || ~isfinite(c) || c <= 0
        error('MedicalImageEnhancement:InvalidParameter', ...
            'transformationLogarithmique c must be a positive finite scalar.');
    end

    cUsed = double(c);
    outWork = min(max(cUsed * (log1p(workImg) / log(2.0)), 0.0), 1.0);
    transformedImage = restoreImageType(outWork, meta, true);
    if nargout >= 3
        qualityScore = safeBrisque(outWork);
    end
end
