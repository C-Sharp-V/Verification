# C#V Verification - Specifications

This is the specification document for the C#V verification package, part of the Contract Analysis With Dafny (CAWD) toolchain.

## Summary

This section is informative only. It provides some context.

The verification package is the only package a project references to enable the C#V contract verification. It contains the tools of the CAWD toolchain that run during the build, the CAWD builder and the CAWD compiler, and the MSBuild files that run them.

When the verification is enabled, the `.targets` file of the package adds a step to the build that runs the CAWD builder after the C# code is compiled. The builder sends the code to the CAWD compiler and displays the errors it reports (see the [CAWD builder specification][cawd-builder-spec]).

The `.props` file of the package also makes some MSBuild properties visible to Roslyn, so that the CAWD analyzer can read them (see the [CAWD analyzer specification][cawd-analyzer-spec]).

## Versioning

This is version 1.0 of the specification.

Future versions of the specification must update the version number as follows:
+ If features are added, only the minor version number is incremented.
+ If existing features are modified or removed, the major version number is incremented, and the minor version number is reset to zero.

## Setup

To enable the contract verification, the project must be modified as follows:

1. Add a reference to the verification package.

```xml
<ItemGroup>
    <PackageReference Include="C-Sharp-V.Verification" Version="1.1.0" />
</ItemGroup>
```

The package is a development dependency: it is not a dependency of the packages of the project. The CAWD builder and the CAWD compiler are not referenced as separate packages.

2. Specify that the project should run the verification step, with:

```xml
<PropertyGroup Condition="'$(Configuration)|$(Platform)'=='Verification|x64'">
    <CawdVerify>true</CawdVerify>
</PropertyGroup>
```

3. In the same project, specify additional properties recognized by the C#V toolchain. This step is optional.

```xml
<PropertyGroup>
    <build_with_csharpv>true</build_with_csharpv>
    <csharpv_compiler_pipe_count>16</csharpv_compiler_pipe_count>
    <csharpv_compiler_thread_count>4</csharpv_compiler_thread_count>
    <csharpv_compiler_timeout>180</csharpv_compiler_timeout>
</PropertyGroup>
<ItemGroup>
    <CompilerVisibleProperty Include="build_with_csharpv" />
</ItemGroup>
```

The first property, `build_with_csharpv`, indicates that Roslyn should use the custom C#V compiler. The verification package does not use this property; it is shown in the specification for information.

The other properties are the options of the CAWD compiler, which the CAWD builder passes to it with the `--pipe-count`, `--thread-count` and `--timeout` options respectively (see the [CAWD compiler Command Line Options section][cawd-compiler-options-spec]). If the user doesn't specify them in their project file, the default values set in the `.props` file apply (see the [Default Options](#default-options) section).

Note that different projects could specify different options. By design, the compiler uses these values the first time it is started, and they are ignored afterward.

The example above uses a dedicated configuration name, `Verification`, instead of `Debug` or `Release`, because verifying code contracts is a lengthy operation. Most users will want to do that only when they can afford the time. This document doesn't explain how to set up the Visual Studio project and solution to add a new configuration.

Note that the verification step is not executed unless `CawdVerify` is `true`. The user can do this in two ways:
+ Compiling a configuration that sets this property (`Verification` in the example above), for example by selecting this configuration as the active one in the Visual Studio IDE, or specifying `-c Verification -p:Platform=x64` in the `dotnet build` command line.
+ Setting this property directly with `-p:CawdVerify=true` on the `dotnet build` command line, which enables the verification of the `Debug` or `Release` configurations.

## Content

The package contains the CAWD builder and the CAWD compiler for each supported platform: `win-x64`, `linux-x64`, `linux-musl-x64` and `osx-x64`. The tools of a platform are in the `tools/{rid}/CawdBuilder` and `tools/{rid}/CawdCompiler` directories, where `{rid}` is the runtime identifier of the platform.

The builder runs with the `dotnet` host, while the compiler is started as an executable for the platform (see the [CAWD interface Starting the Compiler section][cawd-interface-starting-compiler-spec]). This is why the package contains a copy of the tools for each platform.

The package also contains a `.props` file and a `.targets` file in its `build` directory, which MSBuild imports in the projects that reference the package.

## Properties File

### Selecting the Tools

The `.props` file selects the tools for the platform of the .NET SDK that builds the project, and defines `CawdBuilderPath`, the full path of the builder, and `CawdCompilerPath`, the full path of the CAWD compiler (see the [CAWD interface Finding the Compiler section][cawd-interface-finding-compiler-spec]):

```xml
<PropertyGroup>
    <CawdRuntimeIdentifier Condition="'$(CawdRuntimeIdentifier)' == ''">$(NETCoreSdkPortableRuntimeIdentifier)</CawdRuntimeIdentifier>
    <CawdToolsDirectory>$([MSBuild]::NormalizeDirectory('$(MSBuildThisFileDirectory)', '..', 'tools', '$(CawdRuntimeIdentifier)'))</CawdToolsDirectory>
    <CawdBuilderPath>$(CawdToolsDirectory)CawdBuilder\CawdBuilder.dll</CawdBuilderPath>
    <CawdCompilerFileName>CawdCompiler</CawdCompilerFileName>
    <CawdCompilerFileName Condition="$(CawdRuntimeIdentifier.StartsWith('win'))">CawdCompiler.exe</CawdCompilerFileName>
</PropertyGroup>

<PropertyGroup Condition="Exists('$(CawdToolsDirectory)CawdCompiler\$(CawdCompilerFileName)')">
    <CawdCompilerPath>$(CawdToolsDirectory)CawdCompiler\$(CawdCompilerFileName)</CawdCompilerPath>
</PropertyGroup>

<ItemGroup>
    <CompilerVisibleProperty Include="CawdCompilerPath" />
    <CompilerVisibleProperty Include="MSBuildProjectFullPath" />
    <CompilerVisibleProperty Include="IntermediateOutputPath" />
</ItemGroup>
```

On a platform that is not supported, the tools directory doesn't exist and `CawdCompilerPath` stays empty (see the [Checking the Platform](#checking-the-platform) section).

The `CompilerVisibleProperty` items make the path of the compiler, and the project path and intermediate output path used to obtain the compilation ID (see the [CAWD interface Compilation ID section][cawd-interface-compilation-id-spec]), visible to the CAWD analyzer, which reads them from the editorconfig file that MSBuild generates for the compilation. The CAWD builder receives the same values on its command line (see the [Running the Builder](#running-the-builder) section).

### Default Options

The `.props` file also initializes default values for the options of the CAWD compiler, unless they were set before the file is imported, for example in a `Directory.Build.props` file, and makes them visible to Roslyn:

```xml
<PropertyGroup>
    <csharpv_compiler_pipe_count Condition="'$(csharpv_compiler_pipe_count)' == ''">16</csharpv_compiler_pipe_count>
    <csharpv_compiler_thread_count Condition="'$(csharpv_compiler_thread_count)' == ''">0</csharpv_compiler_thread_count>
    <csharpv_compiler_timeout Condition="'$(csharpv_compiler_timeout)' == ''">0</csharpv_compiler_timeout>
</PropertyGroup>

<ItemGroup>
    <CompilerVisibleProperty Include="csharpv_compiler_pipe_count" />
    <CompilerVisibleProperty Include="csharpv_compiler_thread_count" />
    <CompilerVisibleProperty Include="csharpv_compiler_timeout" />
</ItemGroup>
```

The CAWD builder receives these values on its command line, and the item group makes them visible to the CAWD analyzer, so that both start the compiler with the same options.

The defaults are `16` pipes, the value of `DefaultPipeCount` in the CAWD interface, which is also the default of the CAWD compiler, and `0` for the number of threads and the timeout, which tells the CAWD compiler to use its own default. The CAWD builder also uses the number of pipes when looking for a pipe to communicate with the compiler.

## Targets File

The `.targets` file adds the following step to the MSBuild compilation:

```xml
<PropertyGroup Condition="'$(CawdVerify)' == 'true'">
    <ProvideCommandLineArgs>true</ProvideCommandLineArgs>
    <EmitCompilerGeneratedFiles>true</EmitCompilerGeneratedFiles>
    <CompilerGeneratedFilesOutputPath Condition="'$(CompilerGeneratedFilesOutputPath)' == ''">$(IntermediateOutputPath)/generated</CompilerGeneratedFilesOutputPath>
    <CawdArgsFile>$(IntermediateOutputPath)cawd.rsp</CawdArgsFile>
</PropertyGroup>

<ItemGroup Condition="'$(CawdVerify)' == 'true'">
    <CoreCompileCache Include="CawdVerify" />
</ItemGroup>

<Target Name="CawdSaveCompilerArgs"
        AfterTargets="CoreCompile"
        Condition="'$(CawdVerify)' == 'true' and '@(CscCommandLineArgs)' != ''">
    <WriteLinesToFile File="$(CawdArgsFile)"
                      Lines="@(CscCommandLineArgs)"
                      Overwrite="true"
                      WriteOnlyWhenDifferent="true" />
</Target>

<Target Name="CawdCheckPlatform"
        BeforeTargets="CawdVerify"
        Condition="'$(CawdVerify)' == 'true' and '$(DesignTimeBuild)' != 'true' and '$(IsCrossTargetingBuild)' != 'true'">
    <Error Condition="'$(CawdCompilerPath)' == '' or !Exists('$(CawdBuilderPath)')"
           Code="CAWD8100"
           Text="The C#V verification is not available for the '$(CawdRuntimeIdentifier)' platform. The supported platforms are win-x64, linux-x64, linux-musl-x64 and osx-x64." />
</Target>

<Target Name="CawdVerify"
        AfterTargets="Build"
        Condition="'$(CawdVerify)' == 'true' and '$(DesignTimeBuild)' != 'true' and '$(IsCrossTargetingBuild)' != 'true'"
        Inputs="$(CawdArgsFile);@(Compile);@(ReferencePath);$(CawdBuilderPath);$(CawdCompilerPath)"
        Outputs="$(IntermediateOutputPath)cawd.stamp">
    <Exec Command="dotnet &quot;$(CawdBuilderPath)&quot; --project &quot;$(MSBuildProjectFullPath)&quot; --intermediate-output-path &quot;$(IntermediateOutputPath.TrimEnd('\/'))&quot; --compiler-path &quot;$(CawdCompilerPath)&quot; --args &quot;$(CawdArgsFile)&quot; --pipe-count &quot;$(csharpv_compiler_pipe_count)&quot; --thread-count &quot;$(csharpv_compiler_thread_count)&quot; --timeout &quot;$(csharpv_compiler_timeout)&quot;" IgnoreExitCode="true">
        <Output TaskParameter="ExitCode" PropertyName="CawdExitCode" />
    </Exec>
    <Error Condition="'$(CawdExitCode)' != '0'" Code="CAWD8000" Text="The contract verification failed." />
    <Touch Files="$(IntermediateOutputPath)cawd.stamp" AlwaysCreate="true" />
</Target>
```

### Saving the Compiler Arguments

`ProvideCommandLineArgs` makes the `CoreCompile` target return the command line of the C# compiler in the `CscCommandLineArgs` items. The `CawdSaveCompilerArgs` target writes them, one argument per line, to the `cawd.rsp` file in the intermediate output directory, which the builder receives with `--args`.

The `CawdSaveCompilerArgs` target writes the file only when `CoreCompile` runs: when the project is up to date, `CoreCompile` is skipped and the file is kept from the previous build. The SDK skips `CoreCompile` if the items of `CoreCompileCache`, among other inputs, haven't changed. Enabling the verification of a project that is already up to date, for example with `-p:CawdVerify=true`, would then leave no file to read, and no generated files on disk. The `CoreCompileCache` item added when `CawdVerify` is `true` changes these inputs, so that `CoreCompile` runs again when the verification is enabled or disabled.

### Generated Files

`EmitCompilerGeneratedFiles` makes Roslyn write the code produced by source generators to disk, in the directory given with the `/generatedfilesout:` option of the command line. The translation library doesn't verify this code, but needs the symbols it declares, and the builder doesn't run source generators itself: it reads the generated files from this directory (see the [CAWD builder Code Base section][cawd-builder-code-base-spec]).

The `.targets` file also sets `CompilerGeneratedFilesOutputPath`, the directory given with `/generatedfilesout:`, if the project doesn't set it. The SDK gives this property a default value, `$(IntermediateOutputPath)/generated`, only if `EmitCompilerGeneratedFiles` is already `true` when it evaluates its own targets, which happens before the `.targets` files of packages are imported. Without this line, the SDK reports the warning `EmitCompilerGeneratedFiles was true, but no CompilerGeneratedFilesOutputPath was provided` and doesn't write the generated files. The same value as the default of the SDK is used.

### Checking the Platform

The `CawdCheckPlatform` target stops the build with the `CAWD8100` error when the verification is enabled on a platform that the package doesn't support, rather than running the builder without a compiler.

### Running the Builder

The `CawdVerify` target runs the builder after the build, and passes it all the values it needs on its command line (see the [CAWD builder Command Line Arguments section][cawd-builder-arguments-spec]):
+ `--project` is `MSBuildProjectFullPath`.
+ `--intermediate-output-path` is `IntermediateOutputPath`, without its trailing directory separator.
+ `--compiler-path` is `CawdCompilerPath`.
+ `--args` is the file written by the `CawdSaveCompilerArgs` target.
+ `--pipe-count`, `--thread-count` and `--timeout` are the options of the CAWD compiler (see the [Default Options](#default-options) section).

`IntermediateOutputPath` ends with a directory separator, which would escape the closing quote of the argument in a Windows command line: `"obj\x64\Debug\net10.0\"` is read as `obj\x64\Debug\net10.0"` followed by the next arguments. The `.targets` file therefore removes the trailing separator with `TrimEnd`.

The `CawdVerify` target runs only if one of its inputs is newer than the `cawd.stamp` file, which is touched after a successful verification. Its inputs are:
+ The file given with `--args` and the source files, for changes in the code of the project or in the options of the compilation.
+ The referenced assemblies (`@(ReferencePath)`), for changes in the contracts of the assemblies that the project uses, which don't always change the file given with `--args`.
+ The builder itself, so that the code is verified again when the verification package is updated with a new builder.
+ The CAWD compiler, so that the code is verified again when the verification package is updated with a new compiler, which includes the CAWD engine. If the platform is not supported, `CawdCompilerPath` is empty and adds no input, but the `CawdCheckPlatform` target has already stopped the build.

Since the stamp is touched only after a successful verification, a verification that fails or is canceled runs again at the next build.

### Summary Error

The `Exec` task decides whether the command failed from its exit code, and the errors displayed by the builder are not enough to fail the build. If the builder displays an error but exits with zero, `Exec` sets its `ExitCode` output to `-1`. When the exit code is not zero, `Exec` also adds its own error, `MSB3073`, or `MSB3075` for the exit code 5, whose message suggests that the user doesn't have sufficient rights to run the command, since this code means "access denied" on Windows.

For this reason, the `CawdVerify` target runs the builder with `IgnoreExitCode` set to `true`, and the `Error` task reports a single error of its own when the exit code is not zero:

`error CAWD8000: The contract verification failed.`

This error follows the errors displayed by the builder (see the [CAWD builder Error Format section][cawd-builder-error-format-spec]). It also fails the build if the builder ended without displaying an error, for example if it crashed.

## Errors

The `.targets` file reports the following errors.

| Code | Message | Reason |
| ---- | ---- | ---- |
| `CAWD8000` | The contract verification failed. | The CAWD builder exited with a non-zero exit code (see the [Summary Error](#summary-error) section). |
| `CAWD8100` | The C#V verification is not available for the '{rid}' platform. The supported platforms are win-x64, linux-x64, linux-musl-x64 and osx-x64. | The verification is enabled on a platform that the package doesn't support (see the [Checking the Platform](#checking-the-platform) section). |

[cawd-builder-spec]: https://github.com/C-Sharp-V/CawdBuilder/blob/master/Doc/CSharpV-CAWD-Builder-Specifications.md
[cawd-builder-arguments-spec]: https://github.com/C-Sharp-V/CawdBuilder/blob/master/Doc/CSharpV-CAWD-Builder-Specifications.md#command-line-arguments
[cawd-builder-code-base-spec]: https://github.com/C-Sharp-V/CawdBuilder/blob/master/Doc/CSharpV-CAWD-Builder-Specifications.md#code-base
[cawd-builder-error-format-spec]: https://github.com/C-Sharp-V/CawdBuilder/blob/master/Doc/CSharpV-CAWD-Builder-Specifications.md#error-format
[cawd-analyzer-spec]: https://github.com/C-Sharp-V/CawdAnalyzer/blob/master/Doc/CSharpV-CAWD-Analyzer-Specifications.md
[cawd-compiler-options-spec]: https://github.com/C-Sharp-V/CawdCompiler/blob/master/Doc/CSharpV-CAWD-Compiler-Specifications.md#command-line-options
[cawd-interface-compilation-id-spec]: https://github.com/C-Sharp-V/CawdInterface/blob/master/Doc/CSharpV-CAWD-Interface-Specifications.md#compilation-id
[cawd-interface-finding-compiler-spec]: https://github.com/C-Sharp-V/CawdInterface/blob/master/Doc/CSharpV-CAWD-Interface-Specifications.md#finding-the-compiler
[cawd-interface-starting-compiler-spec]: https://github.com/C-Sharp-V/CawdInterface/blob/master/Doc/CSharpV-CAWD-Interface-Specifications.md#starting-the-compiler
