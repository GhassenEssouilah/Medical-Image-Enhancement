function [workImg, meta] = prepareImage(img, funcName)
%PREPAREIMAGE Validate and convert an input image to [0, 1] double precision.
%   [workImg, meta] = prepareImage(img, funcName) validates dimensions,
%   datatype, and finiteness for 2D grayscale or 3-channel RGB images
%   (uint8, uint16, single, double, logical), returning a [0, 1] double
%   array along with metadata required by restoreImageType.

    if nargin < 2 || isempty(funcName)
        funcName = 'MedicalImageEnhancement';
    end

    if isempty(img) || (~isnumeric(img) && ~islogical(img)) || ~isreal(img)
        error('MedicalImageEnhancement:InvalidInput', ...
            '%s requires a non-empty real numeric or logical image.', funcName);
    end

    origClass = class(img);
    supported = {'uint8', 'uint16', 'single', 'double', 'logical'};
    if ~any(strcmp(origClass, supported))
        error('MedicalImageEnhancement:UnsupportedType', ...
            '%s does not support input class "%s". Supported: uint8, uint16, single, double, logical.', ...
            funcName, origClass);
    end

    nd = ndims(img);
    sz = size(img);
    if nd > 3 || sz(1) < 2 || sz(2) < 2 || (nd == 3 && sz(3) ~= 3 && sz(3) ~= 1)
        error('MedicalImageEnhancement:InvalidDimensions', ...
            '%s requires a 2D (MxN) or RGB (MxNx3) image with size >= 2x2.', funcName);
    end

    if isfloat(img) && any(~isfinite(img(:)))
        error('MedicalImageEnhancement:NonFiniteInput', ...
            '%s input image contains NaN or Inf values.', funcName);
    end

    meta = struct();
    meta.origClass = origClass;
    meta.origSize = sz;
    meta.isRGB = (nd == 3 && sz(3) == 3);
    meta.minVal = double(min(img(:)));
    meta.maxVal = double(max(img(:)));
    meta.isConstant = (meta.maxVal - meta.minVal) <= eps(max(1.0, abs(meta.maxVal)));

    if any(strcmp(origClass, {'uint8', 'uint16', 'logical'}))
        workImg = im2double(img);
        meta.scaleMode = 'im2double';
    else
        dImg = double(img);
        if meta.minVal >= 0 && meta.maxVal <= 1
            workImg = dImg;
            meta.scaleMode = 'unit';
        elseif meta.isConstant
            workImg = zeros(size(dImg));
            meta.scaleMode = 'minmax';
        else
            workImg = (dImg - meta.minVal) / (meta.maxVal - meta.minVal);
            meta.scaleMode = 'minmax';
        end
    end
end
