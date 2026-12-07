# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import copy
import os
import sqlite3
import nni
from .constants import NNI_HOME_DIR
from .registry_json import RegistryDataError
from .registry_lock import RegistryLock
from .registry_publication import RegistryPublicationError, publish_registry, read_registry

def config_v0_to_v1(config: dict) -> dict:
    if 'clusterMetaData' not in config:
        return config
    elif 'trainingServicePlatform' in config:
        import copy
        experiment_config = copy.deepcopy(config)
        if experiment_config['trainingServicePlatform'] == 'hybrid':
            inverse_config = {'hybridConfig': experiment_config['clusterMetaData']['hybrid_config']}
            platform_list = inverse_config['hybridConfig']['trainingServicePlatforms']
            for platform in platform_list:
                inverse_config.update(_inverse_cluster_metadata(platform, experiment_config['clusterMetaData']))
            experiment_config.update(inverse_config)
        else:
            inverse_config = _inverse_cluster_metadata(experiment_config['trainingServicePlatform'], experiment_config['clusterMetaData'])
            experiment_config.update(inverse_config)
        experiment_config.pop('clusterMetaData')
        return experiment_config
    else:
        raise RuntimeError('experiment config key `trainingServicePlatform` not found')

def _inverse_cluster_metadata(platform: str, metadata_config: list) -> dict:
    inverse_config = {}
    if platform == 'local':
        inverse_config['trial'] = {}
        for kv in metadata_config:
            if kv['key'] == 'local_config':
                inverse_config['localConfig'] = kv['value']
            elif kv['key'] == 'trial_config':
                inverse_config['trial'] = kv['value']
    elif platform == 'remote':
        for kv in metadata_config:
            if kv['key'] == 'machine_list':
                inverse_config['machineList'] = kv['value']
            elif kv['key'] == 'trial_config':
                inverse_config['trial'] = kv['value']
            elif kv['key'] == 'remote_config':
                inverse_config['remoteConfig'] = kv['value']
    elif platform == 'pai':
        for kv in metadata_config:
            if kv['key'] == 'pai_config':
                inverse_config['paiConfig'] = kv['value']
            elif kv['key'] == 'trial_config':
                inverse_config['trial'] = kv['value']
    elif platform == 'kubeflow':
        for kv in metadata_config:
            if kv['key'] == 'kubeflow_config':
                inverse_config['kubeflowConfig'] = kv['value']
            elif kv['key'] == 'trial_config':
                inverse_config['trial'] = kv['value']
    elif platform == 'frameworkcontroller':
        for kv in metadata_config:
            if kv['key'] == 'frameworkcontroller_config':
                inverse_config['frameworkcontrollerConfig'] = kv['value']
            elif kv['key'] == 'trial_config':
                inverse_config['trial'] = kv['value']
    elif platform == 'aml':
        for kv in metadata_config:
            if kv['key'] == 'aml_config':
                inverse_config['amlConfig'] = kv['value']
            elif kv['key'] == 'trial_config':
                inverse_config['trial'] = kv['value']
    elif platform == 'dlc':
        for kv in metadata_config:
            if kv['key'] == 'dlc_config':
                inverse_config['dlcConfig'] = kv['value']
            elif kv['key'] == 'trial_config':
                inverse_config['trial'] = kv['value']
    elif platform == 'adl':
        for kv in metadata_config:
            if kv['key'] == 'adl_config':
                inverse_config['adlConfig'] = kv['value']
            elif kv['key'] == 'trial_config':
                inverse_config['trial'] = kv['value']
    else:
        raise RuntimeError('training service platform {} not found'.format(platform))
    return inverse_config

class Config:
    '''a util class to load and save config'''
    def __init__(self, experiment_id: str, log_dir: str):
        self.experiment_id = experiment_id
        self.conn = sqlite3.connect(os.path.join(log_dir, experiment_id, 'db', 'nni.sqlite'))
        self.refresh_config()

    def refresh_config(self):
        '''refresh to get latest config'''
        sql = 'select params from ExperimentProfile where id=? order by revision DESC'
        args = (self.experiment_id,)
        self.config = config_v0_to_v1(nni.load(self.conn.cursor().execute(sql, args).fetchone()[0]))

    def get_config(self):
        '''get a value according to key'''
        return self.config

class Experiments:
    '''Maintain experiment list'''
    def __init__(self, home_dir=NNI_HOME_DIR):
        os.makedirs(home_dir, exist_ok=True)
        self.experiment_file = os.path.join(home_dir, '.experiment')
        self.lock = RegistryLock(self.experiment_file)
        self._raw_snapshot = None
        with self.lock:
            self.experiments = self.read_file()

    def _fresh(self):
        self.experiments = self.read_file()
        # Only copy already validated plain registry data, not caller objects.
        return copy.deepcopy(self.experiments)

    def _publish(self, staged):
        # A raw write requires a fresh snapshot after any attempted publication.
        self._raw_snapshot = None
        try:
            publish_registry(self.lock, staged)
        except RegistryPublicationError as error:
            if error.published is True:
                self.experiments = staged
            elif error.published is None:
                # The replacement outcome is uncertain; try to observe the
                # actual registry under the same lock, without replaying it.
                try:
                    _, self.experiments = read_registry(self.lock)
                except BaseException as observation:
                    raise BaseExceptionGroup('Registry publication and readback failed',
                                             [error, observation]) from error
            raise
        else:
            # Update before leaving the lock: a later release error does not
            # undo a successful replacement and must not trigger replay.
            self.experiments = staged

    def add_experiment(self, expId, port, startTime, platform, experiment_name, endTime='N/A', status='INITIALIZED',
                       tag=[], pid=None, webuiUrl=[], logDir='', prefixUrl=None):
        '''set {key:value} pairs to self.experiment'''
        with self.lock:
            staged = self._fresh()
            staged[expId] = {'id': expId, 'port': port, 'startTime': startTime, 'endTime': endTime,
                             'status': status, 'platform': platform, 'experimentName': experiment_name,
                             'tag': tag, 'pid': pid, 'webuiUrl': webuiUrl, 'logDir': str(logDir),
                             'prefixUrl': prefixUrl}
            self._publish(staged)

    def update_experiment(self, expId, key, value):
        '''Update experiment'''
        with self.lock:
            staged = self._fresh()
            if expId not in staged:
                return False
            if type(staged[expId]) is not dict:
                raise RegistryDataError('Cannot update unsupported experiment record')
            if value is None:
                staged[expId].pop(key, None)
            else:
                staged[expId][key] = value
            self._publish(staged)
        return True

    def remove_experiment(self, expId):
        '''remove an experiment by id'''
        with self.lock:
            staged = self._fresh()
            staged.pop(expId, None)
            self._publish(staged)

    def get_all_experiments(self):
        '''return all of experiments'''
        return self.experiments

    def write_file(self):
        '''Publish the caller's mapping under its held lock and current snapshot.'''
        self.lock.held_path
        snapshot = self._raw_snapshot
        if snapshot is None or snapshot[1] is not self.experiments:
            raise RegistryDataError('Registry write requires a current read_file snapshot')
        staged = self.experiments
        self._raw_snapshot = None
        self.experiments = snapshot[2]
        raw, current = read_registry(self.lock)
        self.experiments = current
        if raw != snapshot[0]:
            raise RegistryDataError('Registry snapshot changed before write_file')
        self._publish(staged)

    def read_file(self):
        '''Load a validated mapping under the caller's held registry lock.'''
        self.lock.held_path
        self._raw_snapshot = None
        raw, value = read_registry(self.lock)
        self._raw_snapshot = (raw, value, copy.deepcopy(value))
        return value
