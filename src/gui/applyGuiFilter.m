function [spec, outImg, summaryText] = applyGuiFilter(imageInput, filterName, param1, param2)
%APPLYGUIFILTER Dispatch validated filtering options and return metadata.
%   spec = applyGuiFilter([], filterName) returns UI parameter metadata and
%   defaults for filterName without processing an image.
%   [spec, outImg, summaryText] = applyGuiFilter(imageInput, filterName, param1, param2)
%   validates inputs and runs the selected filter from src/filters/.

    catalog = {
        'None (Pass-through)',              false, '',                      0,    false, '',                    0,    'Returns loaded image unchanged.';
        'Gaussian Smoothing',               true,  'Sigma (> 0)',           1.0,  true,  'Kernel (odd >= 1)',   5,    'Symmetric 2D Gaussian smoothing.';
        'Median (Impulse Noise)',           true,  'Window (odd >= 1)',     3,    false, '',                    0,    'Effective for salt-and-pepper spikes.';
        'Wiener (Local Adaptive)',          true,  'Window (odd >= 1)',     5,    false, '',                    0,    'Adaptive local MSE smoothing.';
        'Low-Pass Butterworth',             true,  'Cutoff (0-0.5 | px)',   0.25, true,  'Order (> 0)',         2,    'Smooth 2D FFT low-pass filter.';
        'Anisotropic Diffusion',            true,  'Iterations (>= 0)',     15,   true,  'Time Step (<= 0.25)', 0.20, 'Perona-Malik edge-preserving diffusion.';
        'Gabor Texture (Oriented)',         true,  'Wavelength (> 0)',      8,    true,  'Orientation (deg)',   0,    'Oriented texture/feature map (NOT general denoising).';
    };

    filterName = char(filterName);
    idx = find(strcmp(catalog(:, 1), filterName), 1);
    if isempty(idx)
        error('MedicalImageEnhancement:InvalidFilter', ...
            'Unknown filter selection "%s".', filterName);
    end

    spec = struct( ...
        'Name',         catalog{idx, 1}, ...
        'UseParam1',    catalog{idx, 2}, ...
        'Param1Label',  catalog{idx, 3}, ...
        'Param1Default',catalog{idx, 4}, ...
        'UseParam2',    catalog{idx, 5}, ...
        'Param2Label',  catalog{idx, 6}, ...
        'Param2Default',catalog{idx, 7}, ...
        'Hint',         catalog{idx, 8}, ...
        'AllNames',     {catalog(:, 1)'});

    outImg = [];
    summaryText = '';
    if isempty(imageInput)
        return;
    end

    if nargin < 3 || isempty(param1), param1 = spec.Param1Default; end
    if nargin < 4 || isempty(param2), param2 = spec.Param2Default; end

    switch filterName
        case 'None (Pass-through)'
            [~, meta] = prepareImage(imageInput, 'applyGuiFilter');
            outImg = imageInput;
            summaryText = sprintf('Filter: None (Pass-through)\nSize: %s | Type: %s', ...
                mat2str(meta.origSize), meta.origClass);
        case 'Gaussian Smoothing'
            [outImg, sUsed] = Gaussian(imageInput, param1, param2);
            summaryText = sprintf('Filter: Gaussian Smoothing\nParams: sigma=%.3g, kernel=%d', ...
                sUsed, round(param2));
        case 'Median (Impulse Noise)'
            [outImg, wUsed] = Median(imageInput, param1);
            summaryText = sprintf('Filter: Median\nParams: window=%d', wUsed(1));
        case 'Wiener (Local Adaptive)'
            [outImg, wUsed] = Wiener(imageInput, param1);
            summaryText = sprintf('Filter: Wiener\nParams: window=%d', wUsed(1));
        case 'Low-Pass Butterworth'
            [outImg, cUsed] = LowPassFilter(imageInput, param1, param2);
            summaryText = sprintf('Filter: Low-Pass Butterworth\nParams: D0=%.2f px, order=%.2g', ...
                cUsed, param2);
        case 'Anisotropic Diffusion'
            [outImg, kUsed, nUsed] = anisotropic_diffusion_auto(imageInput, param1, param2);
            summaryText = sprintf('Filter: Perona-Malik Anisotropic Diffusion\nParams: iter=%d, dt=%.3g, auto-kappa=%.4f', ...
                nUsed, param2, kUsed);
        case 'Gabor Texture (Oriented)'
            [outImg, lamUsed, oriUsed] = GaborFilter(imageInput, param1, param2);
            summaryText = sprintf('Feature Map: Gabor Texture (Non-denoising)\nParams: wavelength=%.2g, orientation=%.1f deg', ...
                lamUsed, oriUsed);
    end
end
