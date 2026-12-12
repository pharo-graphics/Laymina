"
I load Laymina, a layout engine for visualizations.

```
Metacello new
	baseline: 'Laymina';
	repository: 'github://OWNER/Laymina:main/src';
	load
```

Groups: `Core` (package `Laymina`, needs only Containers-RTree v1.0.0, for the spatial index of a layout result), `BlocAdapter` (`Laymina-Bloc`, needs Bloc v3.1.1), `Tests`, and `default` (all of them).

## Design Rationale

- The Bloc adapter group is not called `Bloc`: Metacello confuses a group with a dependency of the same name.
"
Class {
	#name : 'BaselineOfLaymina',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfLaymina',
	#package : 'BaselineOfLaymina'
}

{ #category : 'baselines' }
BaselineOfLaymina >> baseline: spec [
	"The Bloc adapter group cannot be called Bloc: Metacello mixes it up with the Bloc dependency. The studio uses Spec2, which comes with Pharo, so no Spec project is declared. The Bloc adapter requires the advisor for its automatic layout example. The core needs Containers-RTree for the spatial index of a layout result."

	<baseline>
	spec for: #common do: [
		self bloc: spec.
		self containersRTree: spec.
		spec
			package: 'Laymina' with: [ spec requires: #( 'ContainersRTree' ) ];
			package: 'Laymina-Tests' with: [ spec requires: #( 'Laymina' ) ];
			package: 'Laymina-Advisor' with: [ spec requires: #( 'Laymina' ) ];
			package: 'Laymina-Advisor-Tests' with: [ spec requires: #( 'Laymina-Advisor' ) ];
			package: 'Laymina-Bloc' with: [ spec requires: #( 'Laymina' 'Laymina-Advisor' 'Bloc' ) ];
			package: 'Laymina-Bloc-Tests' with: [ spec requires: #( 'Laymina-Bloc' ) ];
			package: 'Laymina-Spec2' with: [ spec requires: #( 'Laymina-Bloc' ) ];
			package: 'Laymina-Spec2-Tests' with: [ spec requires: #( 'Laymina-Spec2' ) ].
		spec
			group: 'Core' with: #( 'Laymina' );
			group: 'Advisor' with: #( 'Laymina-Advisor' );
			group: 'BlocAdapter' with: #( 'Laymina-Bloc' );
			group: 'Studio' with: #( 'Laymina-Spec2' );
			group: 'Tests' with: #( 'Laymina-Tests' 'Laymina-Advisor-Tests' 'Laymina-Bloc-Tests' 'Laymina-Spec2-Tests' );
			group: 'default' with: #( 'Core' 'Advisor' 'BlocAdapter' 'Studio' 'Tests' ) ]
]

{ #category : 'baselines' }
BaselineOfLaymina >> bloc: spec [

	spec baseline: 'Bloc' with: [ spec repository: 'github://pharo-graphics/Bloc:v3.1.1/src' ]
]

{ #category : 'baselines' }
BaselineOfLaymina >> containersRTree: spec [

	spec baseline: 'ContainersRTree' with: [
		spec
			repository: 'github://pharo-containers/Containers-RTree:v1.0.0/src';
			loads: #( 'Containers-RTree' ) ]
]
