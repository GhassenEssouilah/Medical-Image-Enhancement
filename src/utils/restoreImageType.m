function outImg = restoreImageType(workImg, meta, clampUnit)
%RESTOREIMAGETYPE Convert a processed [0, 1] double image back to input class.
%   outImg = restoreImageType(workImg, meta, clampUnit) maps a processed
%   double image back to meta.origClass while preserving range and shape.

    if nargin < 3
        clampUnit = true;
    end

    dOut = double(workImg);
    if clampUnit
        dOut = min(max(dOut, 0.0), 1.0);
    end

    switch meta.origClass
        case 'uint8'
            outImg = im2uint8(dOut);
        case 'uint16'
            outImg = im2uint16(dOut);
        case 'logical'
            outImg = dOut >= 0.5;
        case 'single'
            if strcmp(meta.scaleMode, 'minmax')
                if meta.isConstant
                    outImg = single(repmat(meta.minVal, size(dOut)));
                else
                    outImg = single(dOut * (meta.maxVal - meta.minVal) + meta.minVal);
                end
            else
                outImg = single(dOut);
            end
        otherwise % 'double'
            if strcmp(meta.scaleMode, 'minmax')
                if meta.isConstant
                    outImg = repmat(meta.minVal, size(dOut));
                else
                    outImg = dOut * (meta.maxVal - meta.minVal) + meta.minVal;
                end
            else
                outImg = dOut;
            end
    end
end
