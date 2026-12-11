function [spec, outImg, summaryText, isBinary] = applyGuiTransform(imageInput, transformName, param1, param2)
%APPLYGUITRANSFORM Dispatch validated intensity transforms and thresholding.
%   spec = applyGuiTransform([], transformName) returns UI parameter metadata
%   and defaults for transformName without processing an image.
%   [spec, outImg, summaryText, isBinary] = applyGuiTransform(imageInput, transformName, param1, param2)
%   validates inputs and runs the selected intensity mapping or thresholding.

    catalog = {
        'None',                              false, '',                    0,    false, '',                    0,    'Returns Stage 2 image unchanged.';
        'Linear Contrast Stretch',           true,  'Gain (a)',            1.2,  true,  'Offset (b)',         -0.1,  'Bounded linear mapping clip(a*I + b, 0, 1).';
        'Logarithmic',                       true,  'Scale (c > 0)',       1.0,  false, '',                    0,    'Compresses bright values; enhances dark details.';
        'Exponential',                       true,  'Scale (c > 0)',       1.0,  true,  'Rate (|k| <= 20)',    1.0,  'Expands upper-intensity contrast safely.';
        'Gamma (Power-Law)',                 true,  'Gamma (> 0)',         0.8,  true,  'Scale (c > 0)',       1.0,  'Gamma < 1 brightens; Gamma > 1 darkens.';
        'Histogram Equalization',            false, '',                    0,    false, '',                    0,    'Channel-wise histogram equalization (histeq).';
        'Adaptive Thresholding (Binary)',    true,  'Window (odd >= 3)',   15,   true,  'Sensitivity [0-1]',   0.5,  'Binary segmentation mask (2D logical output).';
    };

    transformName = char(transformName);
    idx = find(strcmp(catalog(:, 1), transformName), 1);
    if isempty(idx)
        error('MedicalImageEnhancement:InvalidTransform', ...
            'Unknown transformation selection "%s".', transformName);
    end

    spec = struct( ...
        'Name',          catalog{idx, 1}, ...
        'UseParam1',     catalog{idx, 2}, ...
        'Param1Label',   catalog{idx, 3}, ...
        'Param1Default', catalog{idx, 4}, ...
        'UseParam2',     catalog{idx, 5}, ...
        'Param2Label',   catalog{idx, 6}, ...
        'Param2Default', catalog{idx, 7}, ...
        'Hint',          catalog{idx, 8}, ...
        'AllNames',      {catalog(:, 1)'});

    outImg = [];
    summaryText = '';
    isBinary = false;
    if isempty(imageInput)
        return;
    end

    if nargin < 3 || isempty(param1), param1 = spec.Param1Default; end
    if nargin < 4 || isempty(param2), param2 = spec.Param2Default; end

    switch transformName
        case 'None'
            [~, meta] = prepareImage(imageInput, 'applyGuiTransform');
            outImg = imageInput;
            summaryText = sprintf('Transform: None\nSize: %s | Type: %s', ...
                mat2str(meta.origSize), meta.origClass);
        case 'Linear Contrast Stretch'
            [outImg, aUsed, bUsed] = TransformationLinear(imageInput, param1, param2);
            summaryText = sprintf('Transform: Linear Contrast Stretch\nParams: a=%.3g, b=%.3g', aUsed, bUsed);
        case 'Logarithmic'
            [outImg, cUsed] = transformationLogarithmique(imageInput, param1);
            summaryText = sprintf('Transform: Logarithmic\nParams: c=%.3g', cUsed);
        case 'Exponential'
            [outImg, cUsed, kUsed] = TransformationExponential(imageInput, param1, param2);
            summaryText = sprintf('Transform: Exponential\nParams: c=%.3g, k=%.3g', cUsed, kUsed);
        case 'Gamma (Power-Law)'
            [outImg, gUsed, cUsed] = TransformationGamma(imageInput, param1, param2);
            summaryText = sprintf('Transform: Gamma (Power-Law)\nParams: gamma=%.3g, c=%.3g', gUsed, cUsed);
        case 'Histogram Equalization'
            [workImg, meta] = prepareImage(imageInput, 'applyGuiTransform');
            outWork = zeros(size(workImg));
            for c = 1:size(workImg, 3)
                outWork(:, :, c) = histeq(workImg(:, :, c));
            end
            outImg = restoreImageType(outWork, meta, true);
            summaryText = 'Transform: Histogram Equalization (histeq)';
        case 'Adaptive Thresholding (Binary)'
            [outImg, wUsed, sUsed] = seuil_adaptatif(imageInput, param1, param2);
            isBinary = true;
            fgFrac = 100.0 * sum(outImg(:)) / numel(outImg);
            summaryText = sprintf('Segmentation: Adaptive Thresholding (Binary)\nParams: window=%d, sensitivity=%.2f | Foreground=%.1f%%', ...
                wUsed, sUsed, fgFrac);
    end
end
