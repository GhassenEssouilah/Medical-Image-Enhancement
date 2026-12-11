function [img, info] = loadMedicalImageFile(fullFileName)
%LOADMEDICALIMAGEFILE Safely load raster or DICOM image without exposing PII.
%   [img, info] = loadMedicalImageFile(fullFileName) loads .dcm, .jpg,
%   .jpeg, .png, .tif, .tiff, or .bmp files, validates finiteness/size via
%   prepareImage, and extracts only non-identifying technical metadata.

    if isempty(fullFileName) || (~ischar(fullFileName) && ~isstring(fullFileName))
        error('MedicalImageEnhancement:InvalidPath', ...
            'Please provide a valid file path.');
    end
    fullFileName = char(fullFileName);
    if ~isfile(fullFileName)
        error('MedicalImageEnhancement:FileNotFound', ...
            'Selected file does not exist.');
    end

    [~, baseName, ext] = fileparts(fullFileName);
    extLower = lower(ext);

    info = struct();
    info.FileName = [baseName ext];
    info.Format = extLower;
    info.IsDicom = strcmp(extLower, '.dcm');
    info.IsMultiFrameSlice1 = false;
    info.TechnicalSummary = '';

    switch extLower
        case {'.jpg', '.jpeg', '.png', '.tif', '.tiff', '.bmp'}
            rawImg = imread(fullFileName);
        case '.dcm'
            rawImg = dicomread(fullFileName);
            try
                dInfo = dicominfo(fullFileName);
                techParts = {};
                if isfield(dInfo, 'Modality') && ~isempty(dInfo.Modality)
                    techParts{end+1} = sprintf('Modality=%s', char(dInfo.Modality));
                end
                if isfield(dInfo, 'BitsAllocated') && ~isempty(dInfo.BitsAllocated)
                    techParts{end+1} = sprintf('Bits=%d', double(dInfo.BitsAllocated));
                end
                if isfield(dInfo, 'PhotometricInterpretation') && ~isempty(dInfo.PhotometricInterpretation)
                    techParts{end+1} = sprintf('Photometric=%s', char(dInfo.PhotometricInterpretation));
                end
                if ~isempty(techParts)
                    info.TechnicalSummary = strjoin(techParts, ', ');
                else
                    info.TechnicalSummary = 'DICOM technical tags unavailable';
                end
            catch
                info.TechnicalSummary = 'DICOM metadata unavailable';
            end
        otherwise
            error('MedicalImageEnhancement:UnsupportedFormat', ...
                'Unsupported format "%s". Supported: .dcm, .jpg, .jpeg, .png, .tif, .tiff, .bmp.', extLower);
    end

    % Squeeze singleton/multiframe DICOM dimensions safely to first 2D/RGB slice
    if ndims(rawImg) == 4
        rawImg = rawImg(:, :, :, 1);
        info.IsMultiFrameSlice1 = true;
    elseif ndims(rawImg) == 3 && size(rawImg, 3) ~= 3 && size(rawImg, 3) ~= 1
        rawImg = rawImg(:, :, 1);
        info.IsMultiFrameSlice1 = true;
    elseif ndims(rawImg) > 4
        error('MedicalImageEnhancement:InvalidDimensions', ...
            'Images with more than 4 dimensions are not supported.');
    end

    [~, prepMeta] = prepareImage(rawImg, 'loadMedicalImageFile');
    img = rawImg;
    info.OrigClass = prepMeta.origClass;
    info.OrigSize = prepMeta.origSize;
    info.IsRGB = prepMeta.isRGB;
    info.IsConstant = prepMeta.isConstant;
end
