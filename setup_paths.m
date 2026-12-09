function root = setup_paths()
%SETUP_PATHS Add all HW6 source folders to the MATLAB path.
%   root = setup_paths() returns the HW6 root folder.
%   third_party/ is NOT added here; src/peaq/PQevalAudioODG.m adds the
%   PEAQ folders only while it runs.
root = fileparts(mfilename('fullpath'));
addpath(root);
addpath(genpath(fullfile(root, 'src')));
end
