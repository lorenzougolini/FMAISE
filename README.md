# UPPAAL #

This repository contains group seminars material and personal coursework for the **Formal Method for AI-Based Systems Engineering** course at La Sapienza Università di Roma. Our group used the **UPPAAL** model checker.

## What is this repository for? ##

* Contains all the seminars presentation, along with example files
* Contains personal coursework of each group component
* Contains a Docker-based setup to run examples via the command line
* Version: 1.0

## How do I get set up? ##

### Set up Docker container

1. **Clone this repository**
```bash
git clone <your-repo-url>
cd <your-repo-folder>
```
2. **Build the Docker image**
```bash
docker build -t uppaal-image .
```
3. **Run the Docker container**
```bash
docker run -it -p 2350:2350 uppaal-container uppaal-image
```
   Optionally add the ```--rm``` option or a ```--name``` argument. 
   If you get the following error:
      Unable to find image 'uppaal-container:latest' locally
      docker: Error response from daemon: pull access denied for uppaal-container, repository does not exist or may require 'docker login'
   Try running
   ```bash
   docker run -it -p 2350:2350 --name uppaal-container uppaal-image
   ```

### Dependencies
All required dependecies are already present in the Docker image

- UPPAAL 5.0.0
- bash, unzip
- java sdk 17.0 

### UPPAAL configuration
You are required to initialize UPPAAL with your own license key.
A license key can be requested at this [link](https://uppaal.veriaal.dk/register.html).

Right after the container startup, run the command
```bash
verifyta -k <YOUR_KEY>
```
and you should see a message confirming your license.

### How to run examples
### 1. Run examples via CLI

**Direct invocation**
You can use the ```verifyta``` CLI from any working directory:
```bash
verifyta [OPTION]... MODEL QUERY
```
Possible options are listed running ```verifyta -h```. The output will not include the queries, but only the results of the checks, associated with the index of the query. If you want to explicitly display which query it's being checked, it is possible to omit the QUERY argument; verifyta will automatically retrieve the queries from the MODEL file.

**Via scripts**
Each seminar-N/ folder includes a scripts/ folder with bash scripts that run the corresponding UPPAAL example models and queries.
Let's say you want to run the example in /seminar-2/. You should execute:
```bash
cd seminars/seminar-2/scripts
./run-example.sh
```
The output is the same as running *verifyta* without the QUERY argument. The option included in the exectutions is ```-q``` to hide the option summary. The standard options used by verfyta are:
```
Options for the verification:
   Generating fastest trace
   Search order is breadth first
   Using conservative space optimisation
   Seed is 1752075817
   State space representation uses minimal constraint systems with future testing
   Using HashMap + Compress integers for discrete state storage
```

### 2. Run examples via containerized server
You can use the Docker container as a remote server to use as engine in the graphic UPPAAL program.

To initialize the server run
```socketserver.sh```
from anywhere in the container. This will initialize the server on the port ```2350``` that we exposed at initialization. 
A confirmation message is displayed, like:
```
UPPAAL Socket Server
Copyright (c) 2011 - 2022, Aalborg University
Copyright (c) 1995 - 2000, Aalborg University and Uppsala University
All rights reserved.
Listening on port 2350
```

Once the remote server is running, you can open the UPPAAL program on your host. In the ```Edit > Engine``` menu it is possible to change the connected engine. The standard option is "Bundled", but you want to select "Remote". ```Engines...``` displays a dialog box where you can modify the options of the available engines.

## Who do I talk to? ##

Group participants:

* Riccardo Capobianco 
* Antonio Cordeiro
* Abdelkareem Abdallah Abdelkareem Jebreel
* Roberta Ronchetti
* Lorenzo Ugolini