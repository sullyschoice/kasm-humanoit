# Kasm base image tag. Images built on 1.20+ bases do not run on Kasm 1.19 and older.
#   1.19.0-rolling-daily -> Kasm 1.19 and older (default)
#   develop              -> Kasm 1.20 (until a 1.20 rolling base tag is published)
ARG BASE_TAG=1.19.0-rolling-daily

# The desktop base already has Google Chrome and GIMP
FROM kasmweb/ubuntu-noble-desktop:${BASE_TAG}
USER root

ENV HOME=/home/kasm-default-profile
ENV STARTUPDIR=/dockerstartup
ENV INST_SCRIPTS=$STARTUPDIR/install
WORKDIR $HOME

######### Customize Container Here ###########

ENV DISABLE_AUTOUPDATER=1 \
    PATH=/opt/npm-global/bin:$PATH

COPY ./src/humanoit/install/ $INST_SCRIPTS/humanoit/
RUN bash $INST_SCRIPTS/humanoit/install_tools.sh
RUN bash $INST_SCRIPTS/humanoit/install_cloth.sh
RUN bash $INST_SCRIPTS/humanoit/install_humanoit.sh && rm -rf $INST_SCRIPTS/humanoit/

COPY ./src/figure/scripts/ /opt/figure/scripts/
COPY ./src/figure/install_blender.sh ./src/figure/blender/ /tmp/figure-build/
RUN chmod +x /opt/figure/scripts/*.sh && bash /tmp/figure-build/install_blender.sh

# Lets the browser and Blender draw and the cloth solver compute on an NVIDIA GPU
ENV NVIDIA_DRIVER_CAPABILITIES=graphics,compat32,utility,compute

COPY ./src/humanoit/project/ /opt/humanoit/project/
COPY ./src/humanoit/skills/ /opt/humanoit/skills/
COPY ./src/humanoit/scripts/ /opt/humanoit/scripts/
RUN bash /opt/humanoit/scripts/desktop_shortcuts.sh && rm /opt/humanoit/scripts/desktop_shortcuts.sh && \
 chmod +x /opt/humanoit/scripts/*.sh && \
 mv /opt/humanoit/scripts/custom_startup.sh $STARTUPDIR/custom_startup.sh

######### End Customizations ###########

RUN chown 1000:0 $HOME
RUN $STARTUPDIR/set_user_permission.sh $HOME

ENV HOME=/home/kasm-user
WORKDIR $HOME
RUN mkdir -p $HOME && chown -R 1000:0 $HOME

USER 1000
