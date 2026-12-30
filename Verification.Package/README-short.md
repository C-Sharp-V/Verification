# C#V Verification

Use the C#V Verification package in your project to enable the C#V contract verification. The package contains the toolchain that runs the verifier and reports verification errors at compilation time.

In addition to that, a separate [analyzer][csharpv-analyzer] package can be installed to report errors in the IDE.

Finally, [the C#V compiler][csharpv-compiler], a modified version of the C# compiler that supports additional features, can be installed to enable the use of the `old` operator in postconditions.

## Supported platforms

The C#V Verification package is supported on Windows, Linux and macOS (macOS is untested).

The project platform must be `x64`. `AnyCPU` is *not* supported.

## Setup

1. Install Dafny 4.11. C#V relies on Dafny for the verification step. Instructions can be found [here](https://dafny.org/latest/Installation), and most users can refer to the "NuGet (Binary)" section in that page, with the version given explicitly:

```text
dotnet tool install --global Dafny --version 4.11.0
```

The .NET tool does not include the Z3 solver that Dafny uses: as that section explains, also install [Z3 4.12.1](https://github.com/Z3Prover/z3/releases/tag/z3-4.12.1) and add its `bin` folder to the `PATH`. Alternatively, the Windows release of Dafny, [dafny-4.11.0-x64-windows-2022.zip](https://github.com/dafny-lang/dafny/releases/tag/v4.11.0), includes Z3: extract it and add its `dafny` folder to the `PATH`.

2. Reference the package:

```xml
<ItemGroup>
    <PackageReference Include="C-Sharp-V.Verification" Version="1.2.7" />
</ItemGroup>
```

The code stays unchanged: there is nothing to call in this package.

3. Enable the `GenerateDocumentationFile` property in your project file:

```xml
<PropertyGroup>
    <GenerateDocumentationFile>true</GenerateDocumentationFile>
</PropertyGroup>
```

C#V relies on this property to verify the documentation tags.

4. Enable the verification. We recommend doing it in a dedicated configuration since it is a lengthy operation:

```xml
<PropertyGroup Condition="'$(Configuration)|$(Platform)'=='Verification|x64'">
    <CawdVerify>true</CawdVerify>
</PropertyGroup>
```

(CAWD stands for Contract Analysis With Dafny.)

The verification can also be enabled from the command line, with `-p:CawdVerify=true`. This works with any configuration, for example `dotnet build -c Release -p:CawdVerify=true`.

5. Optionally, set the options of the CAWD compiler. The defaults are shown below.

```xml
<PropertyGroup>
    <csharpv_compiler_pipe_count>16</csharpv_compiler_pipe_count>
    <csharpv_compiler_thread_count>0</csharpv_compiler_thread_count>
    <csharpv_compiler_timeout>0</csharpv_compiler_timeout>
</PropertyGroup>
```

+ Increase the pipe count if you start many verifications at the same time. Too many simultaneous verifications can fail, but with a higher pipe count they just wait for a free pipe and continue.
+ Increase the thread count if you run many verifications in parallel. The default is 0, which means that the number of threads is automatically set to the number of logical processors.
+ Increase the inactivity timeout to keep the CAWD compiler running for a longer (or shorter) time after the last verification. The value is a number of seconds. A large value keeps the compiler running, serving verification requests as they come. A small value restarts the compiler every time. 0 means the default, an average time of 60 seconds.

## Documentation

See the [full documentation][csharpv-verification-readme] for the list of documentation tags this package supports.

To verify code with loops, you may also need the [C-Sharp-V.LoopInvariant][csharpv-loopinvariant] package, which lets you write loop invariants in plain C#.

[csharpv-verification-readme]: https://github.com/C-Sharp-V/Verification/blob/master/README.md
[csharpv-loopinvariant]: https://github.com/C-Sharp-V/LoopInvariant#readme
