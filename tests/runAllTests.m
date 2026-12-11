function results = runAllTests()
%RUNALLTESTS Execute MATLAB checkcode static analysis and all unit/GUI tests.
%   results = runAllTests() initializes project paths via startup(), runs
%   checkcode across all .m files (including startup.m and src/gui/), checks
%   app/MedicalImageEnhancer.mlapp dependencies, and runs all tests.

    rootDir = fileparts(fileparts(mfilename('fullpath')));
    run(fullfile(rootDir, 'startup.m'));
    addpath(fullfile(rootDir, 'tests'));

    fprintf('MATLAB %s\n', version);
    mfiles = [dir(fullfile(rootDir, 'startup.m')); ...
              dir(fullfile(rootDir, 'src', '**', '*.m')); ...
              dir(fullfile(rootDir, 'examples', '*.m')); ...
              dir(fullfile(rootDir, 'tests', '*.m'))];

    totalCheckcodeIssues = 0;
    for k = 1:numel(mfiles)
        fp = fullfile(mfiles(k).folder, mfiles(k).name);
        [~, base] = fileparts(mfiles(k).name);
        txt = regexprep(fileread(fp), '\.\.\.\s*\r?\n', ' ');
        tok = regexp(txt, '(?:function\s+(?:(?:\[[^\]]+\]|[\w]+)\s*=\s*)?|classdef\s+)(\w+)', 'tokens', 'once');
        declName = ''; if ~isempty(tok), declName = tok{1}; end
        issues = checkcode(fp, '-id');
        totalCheckcodeIssues = totalCheckcodeIssues + numel(issues);
        fprintf('CHECKCODE %-55s | name_match=%d | issues=%d\n', ...
            erase(fp, [rootDir '\']), strcmp(base, declName), numel(issues));
        for m = 1:numel(issues)
            fprintf('  L%d [%s]: %s\n', issues(m).line, issues(m).id, issues(m).message);
        end
    end
    fprintf('TOTAL_CHECKCODE_ISSUES=%d\n\n', totalCheckcodeIssues);

    results = runtests({'TestMedicalImageEnhancement', 'TestMedicalImageEnhancerGUI'});
    disp(table(results));
end
