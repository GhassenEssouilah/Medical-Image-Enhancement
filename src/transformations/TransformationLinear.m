function [transformedImage, aUsed, bUsed, qualityScore] = TransformationLinear(imageInput, a, b)
%TRANSFORMATIONLINEAR Apply bounded linear intensity mapping a*I + b.
%   [transformedImage, aUsed, bUsed, qualityScore] = TransformationLinear(imageInput, a, b)
%   maps normalized intensities [0, 1] using I_out = clip(a * I + b, 0, 1)
%   while preserving input dimensions and datatype.
%
%   When a and b are omitted on a non-constant image, computes a [1%, 99%]
%   percentile contrast stretch. On constant images, defaults to a=1, b=0.

    [workImg, meta] = prepareImage(imageInput, 'TransformationLinear');

    autoParams = (nargin < 2 || isempty(a)) && (nargin < 3 || isempty(b));
    if autoParams
        if meta.isConstant
            aUsed = 1.0;
            bUsed = 0.0;
        else
            if meta.isRGB
                refVals = double(rgb2gray(workImg));
            else
                refVals = workImg;
            end
            pLow = prctile(refVals(:), 1);
            pHigh = prctile(refVals(:), 99);
            if (pHigh - pLow) > 1e-6
                aUsed = 1.0 / (pHigh - pLow);
                bUsed = -pLow * aUsed;
            else
                aUsed = 1.0;
                bUsed = 0.0;
            end
        end
    else
        if nargin < 2 || isempty(a), a = 1.0; end
        if nargin < 3 || isempty(b), b = 0.0; end
        if ~isscalar(a) || ~isnumeric(a) || ~isreal(a) || ~isfinite(a) || ...
                ~isscalar(b) || ~isnumeric(b) || ~isreal(b) || ~isfinite(b)
            error('MedicalImageEnhancement:InvalidParameter', ...
                'TransformationLinear a and b must be finite real scalars.');
        end
        aUsed = double(a);
        bUsed = double(b);
    end

    outWork = min(max(aUsed * workImg + bUsed, 0.0), 1.0);
    transformedImage = restoreImageType(outWork, meta, true);
    if nargout >= 4
        qualityScore = safeBrisque(outWork);
    end
end
