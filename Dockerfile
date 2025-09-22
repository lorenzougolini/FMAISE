FROM ubuntu:latest

RUN useradd -ms /bin/bash uppaal
RUN apt-get -qq update && apt-get -qq upgrade 
RUN apt-get install -qq unzip openjdk-11-jre-headless

USER uppaal
ENV USER=uppaal
WORKDIR /home/uppaal

# Copy your UPPAAL distribution
COPY modelchecker-dir/uppaal-5.0.0-linux64.zip .
RUN unzip uppaal-5.0.0-linux64.zip && rm uppaal-5.0.0-linux64.zip

ENV PATH="/home/uppaal/uppaal-5.0.0-linux64/bin:$PATH"

WORKDIR /home
COPY seminars /home/seminars
COPY case-study /home/case-study

EXPOSE 2350
CMD ["bash"]