function [transformedImage, cUsed, kUsed] = TransformationExponential(imageInput, c, k)
%TRANSFORMATIONEXPONENTIAL Apply bounded exponential intensity transformation.
%   [transformedImage, cUsed, kUsed] = TransformationExponential(imageInput, c, k)
%   applies I_out = clip(c * (exp(k * I) - 1) / (exp(k) - 1), 0, 1) for
%   |k| >= 1e-8 (and linear limit clip(c * I, 0, 1) near k = 0), preventing
%   overflow and preserving input dimensions and datatype.

    [workImg, meta] = prepareImage(imageInput, 'TransformationExponential');

    if nargin < 2 || isempty(c), c = 1.0; end
    if nargin < 3 || isempty(k), k = 1.0; end

    if ~isscalar(c) || ~isnumeric(c) || ~isreal(c) || ~isfinite(c) || c <= 0
        error('MedicalImageEnhancement:InvalidParameter', ...
            'TransformationExponential c must be a positive finite scalar.');
    end
    if ~isscalar(k) || ~isnumeric(k) || ~isreal(k) || ~isfinite(k) || abs(k) > 20
        error('MedicalImageEnhancement:InvalidParameter', ...
            'TransformationExponential k must be a finite scalar with |k| <= 20.');
    end

    cUsed = double(c);
    kUsed = double(k);

    if abs(kUsed) < 1e-8
        outWork = cUsed * workImg;
    else
        outWork = cUsed * (expm1(kUsed * workImg) ./ expm1(kUsed));
    end
    outWork = min(max(outWork, 0.0), 1.0);

    transformedImage = restoreImageType(outWork, meta, true);
end
