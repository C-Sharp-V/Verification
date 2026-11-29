# C#V Verification

The C#V Verification package is the only package a project references to enable the C#V contract verification. It contains the tools of the Contract Analysis With Dafny (CAWD) chain that run during the build, and the MSBuild files that run them.

The package is described in detail in the [C#V Verification specification](Doc/CSharpV-Verification-Specifications.md).

## Setup

1. Reference the package:

```xml
<ItemGroup>
    <PackageReference Include="C-Sharp-V.Verification" Version="1.1.0" />
</ItemGroup>
```

The package is a development dependency: it is not a dependency of the packages of the project.

2. Enable the verification, for example in a dedicated configuration, since it is a lengthy operation:

```xml
<PropertyGroup Condition="'$(Configuration)|$(Platform)'=='Verification|x64'">
    <CawdVerify>true</CawdVerify>
</PropertyGroup>
```

The verification can also be enabled from the command line, with `-p:CawdVerify=true`.

3. Optionally, set the options of the CAWD compiler. The defaults are shown below.

```xml
<PropertyGroup>
    <csharpv_compiler_pipe_count>16</csharpv_compiler_pipe_count>
    <csharpv_compiler_thread_count>0</csharpv_compiler_thread_count>
    <csharpv_compiler_timeout>0</csharpv_compiler_timeout>
</PropertyGroup>
```

## Content

| Tool | Package source | Role |
| ---- | ---- | ---- |
| CAWD builder | `C-Sharp-V.CawdBuilder` | Sends the code of the project to the CAWD compiler after the build, and displays the errors. |
| CAWD compiler | `C-Sharp-V.CawdCompiler` | Verifies the code. A single instance serves all the builds. |

The tools are published as dotnet tool packages, one for each runtime identifier. Such packages cannot be referenced, so the project downloads them with `PackageDownload` and copies their content in `tools/{rid}/{tool}` when it is packed. The versions of the tools are set in `Verification.Package.csproj` (`CawdBuilderVersion` and `CawdCompilerVersion`).

The `.props` file selects the tools for the platform of the .NET SDK that builds the project (`NETCoreSdkPortableRuntimeIdentifier`), and sets `CawdCompilerPath`. It makes `CawdCompilerPath`, `MSBuildProjectFullPath`, `IntermediateOutputPath` and the three `csharpv_compiler_*` options visible to Roslyn, so that the CAWD analyzer can read them. On another platform, the build fails with the `CAWD8100` error when the verification is enabled.

## Packing

Run `pack.bat`. The release package is written to the `nuget` folder, and the debug package, made from the `-Debug` variants of the tools, to the `nuget-debug` folder.
