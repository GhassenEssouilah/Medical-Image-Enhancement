function projectRoot = startup()
%STARTUP Configure project-relative MATLAB paths for Medical Image Enhancement.
%   projectRoot = startup() determines the repository root dynamically from
%   its own location and adds app/, src/ (including subdirectories), and
%   examples/ to the current MATLAB session path without modifying saved
%   global user preferences or unrelated paths.

    projectRoot = fileparts(mfilename('fullpath'));

    srcDir      = fullfile(projectRoot, 'src');
    appDir      = fullfile(projectRoot, 'app');
    examplesDir = fullfile(projectRoot, 'examples');

    if exist(srcDir, 'dir')
        addpath(genpath(srcDir));
    end
    if exist(appDir, 'dir')
        addpath(appDir);
    end
    if exist(examplesDir, 'dir')
        addpath(examplesDir);
    end
end
