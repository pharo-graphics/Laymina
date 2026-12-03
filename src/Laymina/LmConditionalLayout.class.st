"
I lay out the nodes whose model satisfies `condition` with `thenLayout`, the other nodes with `elseLayout`, then place the two groups with `arrangementLayout` (Roassal's conditional layout). A diagram can so show, for instance, the classes in a hierarchy as a tree and the classes alone in a grid. See `LmGroupingLayout` for how groups are arranged.

```
   condition true  -> thenLayout     condition false -> elseLayout
     +-----------+                   +-------------+
     |    [a]    |                   | [x] [y] [z] |
     |   /   \   |                   | [u] [v]     |
     |  [b]  [c] |                   +-------------+
     +-----------+
   the two groups placed side by side by arrangementLayout
```

## Examples

```
LmConditionalLayout exampleLeavesInAGrid.
LmBlocGraphBuilder exampleConditional
```

## Design Rationale

- **The condition is on models**, as the other blocks given to layouts (`LmTreeMapLayout>>weight:`), so users write it in their own terms (`[ :aClass | aClass isAbstract ]`). It is a block, not a parameter: tools cannot edit it.
- **Then group first.** The arrangement layout receives the group of matching nodes first, then the others; an empty group is left out and takes no room.
- **Each group keeps its edges.** The layout of a group sees the edges joining two of its nodes (`LmLevel>>restrictedTo:`), so a tree layout builds its tree; edges between the groups are only drawn.
- Roassal's `ifConnectedThen:` (a condition on edges, not models) is not offered: the condition sees a model only.

## Usage

1. Users create me (`LmConditionalLayout new`), give the `condition:` and the layouts, and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `thenLayout` (a new `LmGridLayout`): places the nodes whose model satisfies the condition.
	- `elseLayout` (a new `LmTreeLayout`): places the others.
	- `arrangementLayout` (a new `LmHorizontalLineLayout`, 40 apart): places the two groups.
	`condition` (default: every node satisfies it) is set with `condition:`.
3. Each new instance gets its own default layouts. I keep no state between two calls of `place:`.

## Invariants and Assumptions

- The condition answers a Boolean for the model of every node of the levels I place; it is evaluated once per node and `place:`.
"
Class {
	#name : 'LmConditionalLayout',
	#superclass : 'LmGroupingLayout',
	#instVars : [
		'condition',
		'thenLayout',
		'elseLayout'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmConditionalLayout class >> description [

	^ 'Lays out the nodes satisfying a condition with one layout and the others with another, then places the two groups with a third layout, each group as one box.'
]

{ #category : 'examples' }
LmConditionalLayout class >> exampleLeavesInAGrid [
	"Inspect a small class hierarchy laid out with the classes having subclasses as a tree and the others in a grid."

	<example>
	| graph |
	graph := self sampleSmall.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmConditionalLayout class >> instanceLeavesInAGrid [
	"A conditional layout for class hierarchies: classes without subclasses in a grid, the other classes as a tree on their left."

	<sampleInstance>
	^ self new
		  condition: [ :each | each isClass and: [ each subclasses isNotEmpty ] ];
		  thenLayout: (LmTreeLayout new
			   verticalGap: 30;
			   yourself);
		  elseLayout: LmGridLayout new;
		  yourself
]

{ #category : 'describing' }
LmConditionalLayout class >> layoutName [

	^ 'Conditional'
]

{ #category : 'describing' }
LmConditionalLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder layout: #thenLayout)
		label: 'Then layout';
		default: LmGridLayout new;
		help: 'Places the nodes whose model satisfies the condition.'.
	(aBuilder layout: #elseLayout)
		label: 'Else layout';
		default: LmTreeLayout new;
		help: 'Places the other nodes.'.
	(aBuilder layout: #arrangementLayout)
		label: 'Arrangement layout';
		default: (LmHorizontalLineLayout new
			 gap: 40;
			 yourself);
		help: 'Places the two groups, each seen as a box enclosing its nodes.'
]

{ #category : 'private - demo' }
LmConditionalLayout class >> sampleLayout [

	^ self instanceLeavesInAGrid
]

{ #category : 'accessing' }
LmConditionalLayout >> condition [

	^ condition
]

{ #category : 'accessing' }
LmConditionalLayout >> condition: aBlock [
	"Use aBlock, taking the model of a node and answering a Boolean, to choose the nodes the then layout places."

	condition := aBlock
]

{ #category : 'accessing' }
LmConditionalLayout >> elseLayout [

	^ elseLayout
]

{ #category : 'accessing' }
LmConditionalLayout >> elseLayout: aLayout [

	elseLayout := aLayout
]

{ #category : 'initialization' }
LmConditionalLayout >> initialize [

	super initialize.
	condition := [ :each | true ].
	thenLayout := LmGridLayout new.
	elseLayout := LmTreeLayout new.
	arrangementLayout := LmHorizontalLineLayout new
		                     gap: 40;
		                     yourself
]

{ #category : 'placing' }
LmConditionalLayout >> place: aLevel [
	"Place the nodes whose model satisfies the condition with the then layout, the others with the else layout, then the two groups with the arrangement layout. An empty group takes no room."

	| matching groups |
	matching := aLevel nodes select: [ :each | condition value: each model ].
	groups := OrderedCollection new.
	matching ifNotEmpty: [ groups add: (thenLayout place: (aLevel restrictedTo: matching)) ].
	matching size < aLevel size ifTrue: [
		groups add: (elseLayout place: (aLevel restrictedTo: (aLevel nodes copyWithoutAll: matching))) ].
	^ self arrange: groups on: aLevel
]

{ #category : 'accessing' }
LmConditionalLayout >> thenLayout [

	^ thenLayout
]

{ #category : 'accessing' }
LmConditionalLayout >> thenLayout: aLayout [

	thenLayout := aLayout
]
