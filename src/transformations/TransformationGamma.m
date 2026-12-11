function [transformedImage, gammaUsed, cUsed] = TransformationGamma(imageInput, gamma, c)
%TRANSFORMATIONGAMMA Apply power-law (gamma) intensity transformation.
%   [transformedImage, gammaUsed, cUsed] = TransformationGamma(imageInput, gamma, c)
%   applies I_out = clip(c * (I .^ gamma), 0, 1) safely for zero, constant,
%   grayscale, and RGB images while preserving input class and dimensions.
%
%   Defaults: gamma = 0.8, c = 1.0.

    [workImg, meta] = prepareImage(imageInput, 'TransformationGamma');

    if nargin < 2 || isempty(gamma), gamma = 0.8; end
    if nargin < 3 || isempty(c),     c = 1.0;     end

    if ~isscalar(gamma) || ~isnumeric(gamma) || ~isreal(gamma) || ~isfinite(gamma) || gamma <= 0
        error('MedicalImageEnhancement:InvalidParameter', ...
            'TransformationGamma gamma must be a positive finite scalar.');
    end
    if ~isscalar(c) || ~isnumeric(c) || ~isreal(c) || ~isfinite(c) || c <= 0
        error('MedicalImageEnhancement:InvalidParameter', ...
            'TransformationGamma c must be a positive finite scalar.');
    end

    gammaUsed = double(gamma);
    cUsed = double(c);

    outWork = min(max(cUsed * (max(workImg, 0.0) .^ gammaUsed), 0.0), 1.0);
    transformedImage = restoreImageType(outWork, meta, true);
end
