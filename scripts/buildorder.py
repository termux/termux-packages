#!/usr/bin/env python3
"Script to generate a build order respecting package dependencies."

import json, os, re, sys

from itertools import filterfalse

termux_arch = os.getenv('TERMUX_ARCH') or 'aarch64'
termux_global_library = os.getenv('TERMUX_GLOBAL_LIBRARY') or 'false'
termux_pkg_library = os.getenv('TERMUX_PACKAGE_LIBRARY') or 'bionic'

def unique_everseen(iterable, key=None):
    """List unique elements, preserving order. Remember all elements ever seen.
    See https://docs.python.org/3/library/itertools.html#itertools-recipes
    Examples:
    unique_everseen('AAAABBBCCDAABBB') --> A B C D
    unique_everseen('ABBCcAD', str.lower) --> A B C D"""
    seen = set()
    seen_add = seen.add
    if key is None:
        for element in filterfalse(seen.__contains__, iterable):
            seen_add(element)
            yield element
    else:
        for element in iterable:
            k = key(element)
            if k not in seen:
                seen_add(k)
                yield element

def die(msg):
    "Exit the process with an error message."
    sys.exit('ERROR: ' + msg)

def remove_nl_and_quotes(var):
    for char in "\"'\n":
        var = var.replace(char, '')
    return var

def read_build_file(path):
    "Read the TERMUX_* assignment lines of a build.sh or *.subpackage.sh file."
    with open(path, encoding="utf-8") as build_script:
        return [line for line in build_script if line.startswith('TERMUX_')]

def parse_build_file_dependencies_with_vars(lines, vars):
    "Extract the dependencies specified in the given variables of a build.sh or *.subpackage.sh file."
    dependencies = []

    for line in lines:
        if line.startswith(vars):
            dependencies_string = remove_nl_and_quotes(line.split('DEPENDS=')[1])

            arch = termux_arch.replace('_', '-')
            dependencies_string = re.sub(r"\${TERMUX_ARCH/_/-}", arch, dependencies_string)
            dependencies_string = re.sub(r"\(.*?\)", "", dependencies_string)
            dependencies.extend(tuple(re.findall(r"[\w+.-]+", d)) if "|" in d else d.strip() for d in dependencies_string.split(",") if d.strip())

    return set(dependencies)

def parse_build_file_dependencies(lines):
    "Extract the dependencies of a build.sh or *.subpackage.sh file."
    return parse_build_file_dependencies_with_vars(lines, ('TERMUX_PKG_DEPENDS', 'TERMUX_PKG_BUILD_DEPENDS', 'TERMUX_SUBPKG_DEPENDS', 'TERMUX_PKG_DEVPACKAGE_DEPENDS'))

def parse_build_file_dep_constraints(lines):
    "Extract version constraints {name: [(op, ver), ...]} from dependency variables."
    vars = ('TERMUX_PKG_DEPENDS=', 'TERMUX_PKG_BUILD_DEPENDS=', 'TERMUX_SUBPKG_DEPENDS=', 'TERMUX_PKG_DEVPACKAGE_DEPENDS=')
    constraints = {}
    for line in lines:
        if line.startswith(vars):
            deps_str = remove_nl_and_quotes(line.split('DEPENDS=', 1)[1])
            for entry in deps_str.split(','):
                entry = entry.strip()
                if not entry or '|' in entry:
                    continue
                match = re.match(r'^([\w+.-]+)\s*\(\s*(>=|<=|>>|<<|>|<|=)\s*([^)\s]+)\s*\)$', entry)
                if match:
                    constraints.setdefault(match.group(1), []).append((match.group(2), match.group(3)))
    return constraints

def parse_build_file_antidependencies(lines):
    "Extract the antidependencies of a build.sh file."
    return parse_build_file_dependencies_with_vars(lines, 'TERMUX_PKG_ANTI_BUILD_DEPENDS')

def parse_build_file_excluded_arches(lines):
    "Extract the excluded arches specified in a build.sh or *.subpackage.sh file."
    arches = []

    for line in lines:
        if line.startswith(('TERMUX_PKG_EXCLUDED_ARCHES', 'TERMUX_SUBPKG_EXCLUDED_ARCHES')):
            arches_string = remove_nl_and_quotes(line.split('ARCHES=')[1])
            for arches_value in re.split(',', arches_string):
                arches.append(arches_value.strip())

    return set(arches)

def parse_build_file_provides(lines):
    "Extract virtual packages from TERMUX_PKG_PROVIDES / TERMUX_SUBPKG_PROVIDES."
    provides = []

    for line in lines:
        if line.startswith(('TERMUX_PKG_PROVIDES=', 'TERMUX_SUBPKG_PROVIDES=')):
            provides_string = remove_nl_and_quotes(line.split('PROVIDES=', 1)[1])
            for entry in provides_string.split(','):
                entry = entry.strip()
                if not entry:
                    continue
                match = re.match(r'^([\w+.-]+)(?:\s*\(\s*=\s*([^)\s]+)\s*\))?$', entry)
                if match:
                    provides.append((match.group(1), match.group(2)))

    return provides

def parse_build_file_variable(lines, var):
    value = None

    for line in lines:
        if line.startswith(var):
            value = remove_nl_and_quotes(line.split('=')[-1])
            break

    return value

def parse_build_file_variable_bool(lines, var):
    return parse_build_file_variable(lines, var) == 'true'

def add_prefix_glibc_to_pkgname(name):
    return name.replace("-static", "-glibc-static") if "static" == name.split("-")[-1] else name+"-glibc"

def has_prefix_glibc(pkgname):
    pkgname = pkgname.split("-")
    return "glibc" in pkgname or "glibc32" in pkgname

class TermuxPackage(object):
    "A main package definition represented by a directory with a build.sh file."
    def __init__(self, dir_path, fast_build_mode):
        self.dir = dir_path
        self.fast_build_mode = fast_build_mode
        self.name = os.path.basename(self.dir)
        self.pkgs_cache = []
        if "gpkg" == self.dir.split("/")[-2] and not has_prefix_glibc(self.name):
            self.name = add_prefix_glibc_to_pkgname(self.name)

        # search package build.sh
        build_sh_path = os.path.join(self.dir, 'build.sh')
        if not os.path.isfile(build_sh_path):
            raise Exception("build.sh not found for package '" + self.name + "'")

        build_sh = read_build_file(build_sh_path)
        self.deps = parse_build_file_dependencies(build_sh)
        self.dep_constraints = parse_build_file_dep_constraints(build_sh)
        self.antideps = parse_build_file_antidependencies(build_sh)
        self.excluded_arches = parse_build_file_excluded_arches(build_sh)
        self.provides = parse_build_file_provides(build_sh)
        self.only_installing = parse_build_file_variable_bool(build_sh, 'TERMUX_PKG_ONLY_INSTALLING')
        self.separate_subdeps = parse_build_file_variable_bool(build_sh, 'TERMUX_PKG_SEPARATE_SUB_DEPENDS')
        self.accept_dep_scr = parse_build_file_variable_bool(build_sh, 'TERMUX_PKG_ACCEPT_PKG_IN_DEP')

        if os.getenv('TERMUX_ON_DEVICE_BUILD') == "true" and termux_pkg_library == "bionic":
            always_deps = ['libc++']
            for dependency_name in always_deps:
                if dependency_name not in self.deps and self.name not in always_deps:
                    self.deps.add(dependency_name)

        # search subpackages
        self.subpkgs = []

        for filename in os.listdir(self.dir):
            if not filename.endswith('.subpackage.sh'):
                continue
            subpkg = TermuxSubPackage(self.dir + '/' + filename, self)
            if termux_arch in subpkg.excluded_arches:
                continue

            self.subpkgs.append(subpkg)

        subpkg = TermuxSubPackage(self.dir + '/' + self.name + '-static' + '.subpackage.sh', self, virtual=True)
        self.subpkgs.append(subpkg)

        self.needed_by = set()  # Populated outside constructor, reverse of deps.

    def __repr__(self):
        return "<{} '{}'>".format(self.__class__.__name__, self.name)

    def recursive_dependencies(self, pkgs_map, dir_root=None):
        "All the dependencies of the package, both direct and indirect."
        result = []
        is_root = dir_root == None
        if is_root:
            dir_root = self.dir
        if is_root or not self.fast_build_mode or not self.separate_subdeps:
            for subpkg in self.subpkgs:
                if f"{self.name}-static" != subpkg.name:
                    self.deps.add(subpkg.name)
                    self.deps |= subpkg.deps
            self.deps -= self.antideps
            self.deps.discard(self.name)
            if not self.fast_build_mode or self.dir == dir_root:
                self.deps.difference_update([subpkg.name for subpkg in self.subpkgs])
        for dependency_name in sorted(self.deps):
            if termux_global_library == "true" and termux_pkg_library == "glibc" and not has_prefix_glibc(dependency_name):
                mod_dependency_name = add_prefix_glibc_to_pkgname(dependency_name)
                dependency_name = mod_dependency_name if mod_dependency_name in pkgs_map else dependency_name
            if dependency_name not in self.pkgs_cache:
                self.pkgs_cache.append(dependency_name)
                dependency_package = pkgs_map[dependency_name]
                if dependency_package.dir != dir_root and dependency_package.only_installing and not self.fast_build_mode:
                    continue
                result += dependency_package.recursive_dependencies(pkgs_map, dir_root)
                if dependency_package.accept_dep_scr or dependency_package.dir != dir_root:
                    result += [dependency_package]
        return unique_everseen(result)

class TermuxSubPackage:
    "A sub-package represented by a ${PACKAGE_NAME}.subpackage.sh file."
    def __init__(self, subpackage_file_path, parent, virtual=False):
        if parent is None:
            raise Exception("SubPackages should have a parent")

        self.name = os.path.basename(subpackage_file_path).split('.subpackage.sh')[0]
        if "gpkg" == subpackage_file_path.split("/")[-3] and not has_prefix_glibc(self.name):
            self.name = add_prefix_glibc_to_pkgname(self.name)
        self.parent = parent
        self.deps = set([parent.name])
        self.only_installing = parent.only_installing
        self.accept_dep_scr = parent.accept_dep_scr
        self.excluded_arches = set()
        self.provides = []
        self.dep_constraints = {}
        if not virtual:
            subpackage_sh = read_build_file(subpackage_file_path)
            self.deps |= parse_build_file_dependencies(subpackage_sh)
            self.dep_constraints = parse_build_file_dep_constraints(subpackage_sh)
            self.excluded_arches |= parse_build_file_excluded_arches(subpackage_sh)
            self.provides = parse_build_file_provides(subpackage_sh)
        self.dir = parent.dir

        self.needed_by = set()  # Populated outside constructor, reverse of deps.

    def __repr__(self):
        return "<{} '{}' parent='{}'>".format(self.__class__.__name__, self.name, self.parent)

    def recursive_dependencies(self, pkgs_map, dir_root=None):
        """All the dependencies of the subpackage, both direct and indirect.
        Only relevant when building in fast-build mode"""
        result = []
        if not dir_root:
            dir_root = self.dir
        for dependency_name in sorted(self.deps):
            if dependency_name == self.parent.name:
                self.parent.deps.discard(self.name)
            dependency_package = pkgs_map[dependency_name]
            if dependency_package not in self.parent.subpkgs:
                result += dependency_package.recursive_dependencies(pkgs_map, dir_root=dir_root)
            if dependency_package.accept_dep_scr or dependency_package.dir != dir_root:
                result += [dependency_package]
        return unique_everseen(result)

def _ver_tuple(ver):
    return tuple(int(p) if p.isdigit() else 0 for p in re.split(r'[._-]', ver))

def _matches_constraint(prov_ver, op, req_ver):
    if prov_ver is None:
        return False
    a, b = _ver_tuple(prov_ver), _ver_tuple(req_ver)
    if op == '=':
        return a == b
    if op == '>=':
        return a >= b
    if op == '<=':
        return a <= b
    if op in ('>>', '>'):
        return a > b
    if op in ('<<', '<'):
        return a < b
    return False

def _pick_provider(providers, constraints=None):
    "Pick the provider with the highest version matching all constraints."
    if constraints:
        providers = [
            item for item in providers
            if all(_matches_constraint(item[0], op, req) for op, req in constraints)
        ]
        if not providers:
            return None
    def key(item):
        ver, pkg = item
        if ver is not None:
            return (1, _ver_tuple(ver), pkg.name)
        return (0, (), pkg.name)
    return max(providers, key=key)[1].name

def resolve_package_dependencies(all_packages, pkgs_map, provides_map=None):
    "Resolve alternative and virtual dependencies for the target architecture."
    provides_map = provides_map or {}

    def resolve_name(name, constraints=None):
        if name in pkgs_map:
            return name
        if name in provides_map:
            return _pick_provider(provides_map[name], constraints)
        return None

    for pkg in all_packages:
        resolved_deps = set()
        for dep in pkg.deps:
            if isinstance(dep, tuple):
                resolved_dep = next((r for alt in dep if (r := resolve_name(alt)) is not None), None)
                if not resolved_dep:
                    die('Package %s depends on non-existing package(s) "%s"' % (pkg.name, ' | '.join(dep)))
                resolved_deps.add(resolved_dep)
            else:
                resolved_dep = resolve_name(dep, pkg.dep_constraints.get(dep))
                if resolved_dep is None:
                    die('Package %s depends on non-existing package "%s"' % (pkg.name, dep))
                resolved_deps.add(resolved_dep)
        pkg.deps = resolved_deps

def read_packages_from_directories(directories, fast_build_mode, full_buildmode):
    """Construct a map from package name to TermuxPackage.
    Subpackages are mapped to the parent package if fast_build_mode is false."""
    pkgs_map = {}
    provides_map = {}
    all_packages = []

    if full_buildmode:
        # Ignore directories and get all folders from repo.json file
        with open ('repo.json') as f:
            data = json.load(f)
        directories = []
        for d in data.keys():
            if d != "pkg_format":
                directories.append(d)

    for package_dir in directories:
        for pkgdir_name in sorted(os.listdir(package_dir)):
            dir_path = package_dir + '/' + pkgdir_name
            if os.path.isfile(dir_path + '/build.sh'):
                new_package = TermuxPackage(package_dir + '/' + pkgdir_name, fast_build_mode)

                if termux_arch in new_package.excluded_arches:
                    continue

                if new_package.name in pkgs_map:
                    die('Duplicated package: ' + new_package.name)
                else:
                    pkgs_map[new_package.name] = new_package
                all_packages.append(new_package)
                for prov_name, prov_ver in new_package.provides:
                    provides_map.setdefault(prov_name, []).append((prov_ver, new_package))

                for subpkg in new_package.subpkgs:
                    if termux_arch in subpkg.excluded_arches:
                        continue
                    if subpkg.name in pkgs_map:
                        die('Duplicated package: ' + subpkg.name)
                    elif fast_build_mode:
                        pkgs_map[subpkg.name] = subpkg
                        target_pkg = subpkg
                    else:
                        pkgs_map[subpkg.name] = new_package
                        target_pkg = new_package
                    all_packages.append(subpkg)
                    for prov_name, prov_ver in subpkg.provides:
                        provides_map.setdefault(prov_name, []).append((prov_ver, target_pkg))

    resolve_package_dependencies(all_packages, pkgs_map, provides_map)

    for pkg in all_packages:
        for dependency_name in pkg.deps:
            dep_pkg = pkgs_map[dependency_name]
            if fast_build_mode or not isinstance(pkg, TermuxSubPackage):
                dep_pkg.needed_by.add(pkg)
    return pkgs_map

def generate_full_buildorder(pkgs_map):
    "Generate a build order for building all packages."
    build_order = []

    # List of all TermuxPackages without dependencies
    leaf_pkgs = [pkg for pkg in pkgs_map.values() if not pkg.deps]

    if not leaf_pkgs:
        die('No package without dependencies - where to start?')

    # Sort alphabetically:
    pkg_queue = sorted(leaf_pkgs, key=lambda p: p.name)

    # Topological sorting
    visited = set()

    # Tracks non-visited deps for each package
    remaining_deps = {}
    for name, pkg in pkgs_map.items():
        remaining_deps[name] = set(pkg.deps)
        for subpkg in pkg.subpkgs:
            remaining_deps[subpkg.name] = set(subpkg.deps)

    while pkg_queue:
        pkg = pkg_queue.pop(0)
        if pkg.name in visited:
            continue

        # print("Processing {}:".format(pkg.name), pkg.needed_by)
        visited.add(pkg.name)
        build_order.append(pkg)

        for other_pkg in sorted(pkg.needed_by, key=lambda p: p.name):
            # Remove this pkg from deps
            remaining_deps[other_pkg.name].discard(pkg.name)
            # ... and all its subpackages
            remaining_deps[other_pkg.name].difference_update(
                [subpkg.name for subpkg in pkg.subpkgs]
            )

            if not remaining_deps[other_pkg.name]:  # all deps were already appended?
                pkg_queue.append(other_pkg)  # should be processed

    if set(pkgs_map.values()) != set(build_order):
        print("ERROR: Cycle exists. Remaining: ", file=sys.stderr)
        for name, pkg in pkgs_map.items():
            if pkg not in build_order:
                print(name, remaining_deps[name], file=sys.stderr)

        # Print cycles so we have some idea where to start fixing this.
        def find_components(deps):
            """Yield the strongly connected components of the dependency graph."""
            order, low, stack, done = {}, {}, [], set()
            def visit(pkg):
                order[pkg] = low[pkg] = len(order)
                stack.append(pkg)
                for dep in deps[pkg]:
                    if dep not in order:
                        yield from visit(dep)
                        low[pkg] = min(low[pkg], low[dep])
                    elif dep not in done:
                        low[pkg] = min(low[pkg], order[dep])
                if low[pkg] == order[pkg]:
                    component = set(stack[stack.index(pkg):])
                    del stack[-len(component):]
                    done.update(component)
                    yield component

            for pkg in deps:
                if pkg not in order:
                    yield from visit(pkg)

        def find_cycles(deps, component, path):
            """Yield every cycle starting at path[0], searching only its component."""
            for dep in deps[path[-1]]:
                if dep == path[0]:
                    yield (*path, dep)
                elif dep in component and dep not in path:
                    yield from find_cycles(deps, component, path + [dep])

        cycles = set()
        for component in find_components(remaining_deps):
            for pkg in component:
                cycles.update(find_cycles(remaining_deps, component, [pkg]))
        for cycle in sorted(cycles):
            print(f"cycle: {' -> '.join(cycle)}", file=sys.stderr)

        sys.exit(1)

    return build_order

def generate_target_buildorder(target_path, pkgs_map, fast_build_mode):
    "Generate a build order for building the dependencies of the specified package."
    if target_path.endswith('/'):
        target_path = target_path[:-1]

    package_name = os.path.basename(target_path)
    if "gpkg" == target_path.split("/")[-2] and not has_prefix_glibc(package_name):
        package_name = add_prefix_glibc_to_pkgname(package_name)
    package = pkgs_map[package_name]
    # Do not depend on any sub package
    if fast_build_mode:
        package.deps.difference_update([subpkg.name for subpkg in package.subpkgs])
    return package.recursive_dependencies(pkgs_map)

def main():
    "Generate the build order either for all packages or a specific one."
    import argparse

    parser = argparse.ArgumentParser(description='Generate order in which to build dependencies for a package. Generates')
    parser.add_argument('-i', default=False, action='store_true',
                        help='Generate dependency list for fast-build mode. This includes subpackages in output since these can be downloaded.')
    parser.add_argument('package', nargs='?',
                        help='Package to generate dependency list for.')
    parser.add_argument('package_dirs', nargs='*',
                        help='Directories with packages. Can for example point to "../community-packages/packages". Note that the packages suffix is no longer added automatically if not present.')
    args = parser.parse_args()
    fast_build_mode = args.i
    package = args.package
    packages_directories = args.package_dirs

    if not package:
        full_buildorder = True
    else:
        full_buildorder = False

    if fast_build_mode and full_buildorder:
        die('-i mode does not work when building all packages')

    if not full_buildorder:
        for path in packages_directories:
            if not os.path.isdir(path):
                die('Not a directory: ' + path)

    if package:
        if package[-1] == "/":
            package = package[:-1]
        if not os.path.isdir(package):
            die('Not a directory: ' + package)
        if not os.path.relpath(os.path.dirname(package), '.') in packages_directories:
            packages_directories.insert(0, os.path.dirname(package))
    pkgs_map = read_packages_from_directories(packages_directories, fast_build_mode, full_buildorder)

    if full_buildorder:
        build_order = generate_full_buildorder(pkgs_map)
    else:
        build_order = generate_target_buildorder(package, pkgs_map, fast_build_mode)

    for pkg in build_order:
        pkg_name = pkg.name
        if termux_global_library == "true" and termux_pkg_library == "glibc" and not has_prefix_glibc(pkg_name):
            pkg_name = add_prefix_glibc_to_pkgname(pkg_name)
        print("%-30s %s" % (pkg_name, pkg.dir))

if __name__ == '__main__':
    main()
