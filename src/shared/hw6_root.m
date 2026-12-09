function root = hw6_root()
%HW6_ROOT Absolute path of the HW6 folder (two levels above this file).
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end
