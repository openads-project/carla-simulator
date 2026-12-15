# Writes the package's Dockerfile from Util/Docker/Release.Dockerfile: the
# "# CARLA-PACKAGE-COPY" line becomes one COPY per file of 256 MiB or more and
# a last COPY of everything else. Each large file, the IoStore container
# partitions above all (see CARLA_PACKAGE_IOSTORE_PARTITION_SIZE_MB), is then an
# image layer of its own: the GitHub Container registry documents a limit of
# 10 GB per layer and of 10 minutes per upload, and a push that drops repeats
# one layer instead of all content. Runs once the package is archived and
# flattened, when its files are in place.
#
# Inputs: CARLA_WORKSPACE_PATH, CARLA_PACKAGE_ARCHIVE_PATH

set (TEMPLATE ${CARLA_WORKSPACE_PATH}/Util/Docker/Release.Dockerfile)
set (MARKER "\n# CARLA-PACKAGE-COPY\n")
math (EXPR LAYER_FILE_SIZE "256 * 1024 * 1024")

file (READ ${TEMPLATE} DOCKERFILE)
string (FIND "${DOCKERFILE}" "${MARKER}" FIRST_MARKER)
string (FIND "${DOCKERFILE}" "${MARKER}" LAST_MARKER REVERSE)
if (FIRST_MARKER EQUAL -1 OR NOT FIRST_MARKER EQUAL LAST_MARKER)
  message (FATAL_ERROR "${TEMPLATE} needs exactly one line \"# CARLA-PACKAGE-COPY\".")
endif ()

file (GLOB_RECURSE PACKAGE_FILES
  LIST_DIRECTORIES false
  RELATIVE ${CARLA_PACKAGE_ARCHIVE_PATH}
  ${CARLA_PACKAGE_ARCHIVE_PATH}/*)
list (SORT PACKAGE_FILES COMPARE NATURAL)

set (COPIES)
set (EXCLUDES)
set (LAYER_COUNT 0)
foreach (PACKAGE_FILE ${PACKAGE_FILES})
  if (IS_SYMLINK ${CARLA_PACKAGE_ARCHIVE_PATH}/${PACKAGE_FILE})
    continue ()
  endif ()
  file (SIZE ${CARLA_PACKAGE_ARCHIVE_PATH}/${PACKAGE_FILE} FILE_SIZE)
  if (FILE_SIZE LESS LAYER_FILE_SIZE)
    continue ()
  endif ()
  # COPY sources and --exclude patterns are unquoted globs.
  if (PACKAGE_FILE MATCHES "[ \t\"'\\\\*?[]")
    message (FATAL_ERROR "Cannot give ${PACKAGE_FILE} a layer of its own: its path needs quoting.")
  endif ()
  cmake_path (GET PACKAGE_FILE PARENT_PATH FILE_DIR)
  if ("${FILE_DIR}" STREQUAL "")
    set (FILE_DIR .)
  endif ()
  string (APPEND COPIES "COPY --chown=carla:carla ${PACKAGE_FILE} ${FILE_DIR}/\n")
  string (APPEND EXCLUDES " \\\n    --exclude=${PACKAGE_FILE}")
  math (EXPR LAYER_COUNT "${LAYER_COUNT} + 1")
endforeach ()
string (APPEND COPIES "COPY --chown=carla:carla${EXCLUDES} \\\n    . .\n")

string (REPLACE "${MARKER}" "\n${COPIES}" DOCKERFILE "${DOCKERFILE}")
file (WRITE ${CARLA_PACKAGE_ARCHIVE_PATH}/Dockerfile "${DOCKERFILE}")

message (STATUS "Wrote ${CARLA_PACKAGE_ARCHIVE_PATH}/Dockerfile: ${LAYER_COUNT} file(s) of 256 MiB or more in layers of their own")
