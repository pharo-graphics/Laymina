"
I am one run of `LmWidthBoundedLayerer`: I fill the layers of a level from the top, each with the available nodes (all their predecessors have a layer, above by their minimum length), in priority order, as long as the layer stays within the maximum width of my layerer, edges passing through included. `layers` answers the layer of each node.

## Examples

```
LmWidthBoundedLayeringRun exampleLayerCount
```

## Design Rationale

- I keep up to date, as nodes get a layer, what the layerer used to compute again for every layer: the nodes available (a count of predecessors still without a layer), the first layer each may go in, and the number of edges passing through the next layer (a node ends the edges coming to it and starts its own). Selecting the ready nodes among all the nodes and counting the passing edges from all the placed ones made the layering quadratic: 2000 nodes and 5000 edges went from 3.5 s to 0.26 s, with the same layers.
- The available nodes stay in priority order: the new ones are sorted alone and merged in (`merge:with:`), since sorting all of them again for each layer took half of the time.

## Usage

`LmWidthBoundedLayerer>>layersOf:connections:` creates me (`layerer:level:predecessors:successors:order:`) and asks me `layers`; I am then dropped.
"
Class {
	#name : 'LmWidthBoundedLayeringRun',
	#superclass : 'Object',
	#instVars : [
		'layerer',
		'level',
		'predecessors',
		'successors',
		'ranks',
		'layers',
		'missing',
		'earliest',
		'available',
		'passing'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmWidthBoundedLayeringRun class >> exampleLayerCount [
	"Inspect how many layers a random graph of 200 nodes needs when its layers stay within 600 pixels."

	<example>
	^ self instanceOnRandomGraph layers values max inspect
]

{ #category : 'instances' }
LmWidthBoundedLayeringRun class >> instanceOnRandomGraph [
	"A run on a random acyclic graph of 200 nodes and 500 edges, its layers at most 600 pixels wide."

	<sampleInstance>
	| level layerer predecessors successors |
	level := LmLevel childrenOf: LmSugiyamaBenchmark instanceSmall graph.
	layerer := LmWidthBoundedLayerer maximumWidth: 600 nodeGap: 20.
	predecessors := layerer adjacencyOf: level from: level connections using: [ :each | each value -> each key ].
	successors := layerer adjacencyOf: level from: level connections using: [ :each | each ].
	^ self
		  layerer: layerer
		  level: level
		  predecessors: predecessors
		  successors: successors
		  order: (layerer priorityOrderOf: level predecessors: predecessors successors: successors)
]

{ #category : 'instance creation' }
LmWidthBoundedLayeringRun class >> layerer: aLayerer level: aLevel predecessors: aPredecessorDictionary successors: aSuccessorDictionary order: anArray [
	"Answer a run layering the nodes of aLevel, taken in the priority order anArray, within the width of aLayerer."

	^ self new
		  setLayerer: aLayerer
		  level: aLevel
		  predecessors: aPredecessorDictionary
		  successors: aSuccessorDictionary
		  order: anArray
]

{ #category : 'private' }
LmWidthBoundedLayeringRun >> fill: aLayer [
	"Put in aLayer, in priority order, the available nodes allowed there (their predecessors above by their minimum length) that keep it within the maximum width; the first one always goes in, so that every layer with such a node gets one. Then count the edges passing through the next layer: a node ends the edges coming to it and starts its own."

	| nodes width layerPassing placed |
	nodes := 0.
	width := 0.
	layerPassing := passing.
	placed := OrderedCollection new.
	available do: [ :each |
		(earliest at: each) <= aLayer ifTrue: [
			| newWidth newPassing |
			newWidth := width + (level extentOf: each) x.
			newPassing := layerPassing - (predecessors at: each) size.
			(nodes = 0 or: [ (layerer widthOf: newWidth nodes: nodes + 1 passing: newPassing) <= layerer maximumWidth ]) ifTrue: [
				layers at: each put: aLayer.
				nodes := nodes + 1.
				width := newWidth.
				layerPassing := newPassing.
				placed add: each ] ] ].
	passing := placed inject: layerPassing into: [ :sum :each | sum + (successors at: each) size ].
	self release: placed from: aLayer
]

{ #category : 'running' }
LmWidthBoundedLayeringRun >> layers [
	"Fill the layers from the top until every node has one, and answer the layer of each node."

	| layer |
	layer := 0.
	[ layers size < level size ] whileTrue: [
		layer := layer + 1.
		self fill: layer ].
	^ layers
]

{ #category : 'private' }
LmWidthBoundedLayeringRun >> merge: aSortedCollection with: anotherSortedCollection [
	"Answer the nodes of both collections, each in priority order, in priority order."

	| merged index |
	anotherSortedCollection ifEmpty: [ ^ aSortedCollection ].
	merged := OrderedCollection new: aSortedCollection size + anotherSortedCollection size.
	index := 1.
	aSortedCollection do: [ :each |
		[ index <= anotherSortedCollection size and: [ (ranks at: (anotherSortedCollection at: index)) < (ranks at: each) ] ]
			whileTrue: [
				merged add: (anotherSortedCollection at: index).
				index := index + 1 ].
		merged add: each ].
	index to: anotherSortedCollection size do: [ :each | merged add: (anotherSortedCollection at: each) ].
	^ merged
]

{ #category : 'private' }
LmWidthBoundedLayeringRun >> release: someNodes from: aLayer [
	"someNodes got aLayer: they leave the available nodes, and each successor of theirs gets the layer it may start at; those whose predecessors all have a layer become available, merged in priority order."

	| placed newcomers |
	someNodes ifEmpty: [ ^ self ].
	placed := IdentitySet withAll: someNodes.
	newcomers := OrderedCollection new.
	someNodes do: [ :node |
		(successors at: node) do: [ :each |
			earliest at: each put: ((earliest at: each ifAbsent: [ 1 ]) max: aLayer + (level minimumLengthBetween: node and: each)).
			missing at: each put: (missing at: each) - 1.
			(missing at: each) = 0 ifTrue: [ newcomers add: each ] ] ].
	available := self
		             merge: (available reject: [ :each | placed includes: each ])
		             with: (newcomers sort: [ :a :b | (ranks at: a) <= (ranks at: b) ])
]

{ #category : 'initialization' }
LmWidthBoundedLayeringRun >> setLayerer: aLayerer level: aLevel predecessors: aPredecessorDictionary successors: aSuccessorDictionary order: anArray [

	layerer := aLayerer.
	level := aLevel.
	predecessors := aPredecessorDictionary.
	successors := aSuccessorDictionary.
	ranks := IdentityDictionary new.
	anArray doWithIndex: [ :each :index | ranks at: each put: index ].
	layers := IdentityDictionary new.
	missing := IdentityDictionary new.
	earliest := IdentityDictionary new.
	available := OrderedCollection new.
	passing := 0.
	anArray do: [ :each |
		missing at: each put: (aPredecessorDictionary at: each) size.
		(aPredecessorDictionary at: each) ifEmpty: [
			earliest at: each put: 1.
			available add: each ] ]
]
