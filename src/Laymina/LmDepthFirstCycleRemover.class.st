"
I am the cycle removal phase of `LmSugiyamaLayout`: walking the level depth-first in level order, I reverse every connection leading back to a node still being visited, which makes the connections acyclic.

```
   a -> b -> c -> a           depth-first from a: c -> a leads back
                              to a, still being visited: reversed
   layered:   a               a
              |               v
              b               b
              |               v
              c --(drawn up)--+   c -> a keeps its arrow toward a
```

## Examples

```
LmDepthFirstCycleRemover exampleCycle
```

## Design Rationale

- A depth-first walk is simple and deterministic; it does not minimize the number of reversed edges, and depends on where the walk starts. `LmGreedyCycleRemover` reverses fewer, but its drawings often have more crossings (see its comment), so I stay the default: following the insertion order keeps related nodes together for the later phases. dot breaks cycles the same way.

## Usage

`LmSugiyamaLayout` holds me and sends `acyclicConnectionsOf:`, which answers a Dictionary from each connection to the one used for layering. I am stateless.
"
Class {
	#name : 'LmDepthFirstCycleRemover',
	#superclass : 'Object',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmDepthFirstCycleRemover class >> exampleCycle [
	"Inspect how a three node cycle is made acyclic: the edge from c back to a is reversed."

	<example>
	| graph level |
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 20 @ 10 ].
	#( #( #a #b ) #( #b #c ) #( #c #a ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	level := LmLevel childrenOf: graph.
	^ (self instanceDefault acyclicConnectionsOf: level) inspect
]

{ #category : 'instances' }
LmDepthFirstCycleRemover class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'removing cycles' }
LmDepthFirstCycleRemover >> acyclicConnectionsOf: aLevel [
	"Answer a Dictionary mapping each connection of aLevel (source -> target) to the connection used for layering: itself, or reversed when it closes a cycle in a depth-first walk taken in level order."

	| states result |
	states := IdentityDictionary new.
	result := Dictionary new.
	aLevel nodes do: [ :each |
		(states includesKey: each) ifFalse: [
			self
				visit: each
				in: aLevel
				states: states
				into: result ] ].
	^ result
]

{ #category : 'removing cycles' }
LmDepthFirstCycleRemover >> visit: aNode in: aLevel states: aDictionary into: aResult [

	aDictionary at: aNode put: #visiting.
	(aLevel successorsOf: aNode) do: [ :each |
		(aDictionary at: each ifAbsent: [ #unvisited ]) = #visiting
			ifTrue: [ aResult at: aNode -> each put: each -> aNode ]
			ifFalse: [
				aResult at: aNode -> each put: aNode -> each.
				(aDictionary includesKey: each) ifFalse: [
					self
						visit: each
						in: aLevel
						states: aDictionary
						into: aResult ] ] ].
	aDictionary at: aNode put: #done
]
