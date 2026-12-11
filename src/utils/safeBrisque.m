function score = safeBrisque(img)
%SAFEBRISQUE Compute no-reference BRISQUE score with constant/small guards.
%   score = safeBrisque(img) returns the BRISQUE quality score (lower is
%   better perceptual quality) for non-constant images at least 16x16, or
%   NaN if BRISQUE is undefined or unavailable.

    score = NaN;
    if isempty(img) || size(img, 1) < 16 || size(img, 2) < 16
        return;
    end
    d = im2double(img);
    if size(d, 3) == 3
        d = rgb2gray(d);
    end
    if (max(d(:)) - min(d(:))) <= 1e-8
        return;
    end
    try
        score = brisque(d);
    catch
        score = NaN;
    end
end
